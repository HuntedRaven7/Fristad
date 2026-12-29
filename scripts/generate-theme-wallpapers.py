#!/usr/bin/env python3
"""Generate Fristad's original procedural theme wallpapers and previews.

Every generated still is derived solely from a theme's colors.toml palette, so
no upstream Omarchy art, third-party photography or AI-generated assets enter
the shipped tree. Run after changing a palette:

    python3 scripts/generate-theme-wallpapers.py [--theme <name>] [--preview-only]

The three variants are drawn at 640x360 and smoothly upscaled to 2560x1440
with ImageMagick, which keeps the PNGs small and the gradients band-free.
"""

import argparse
import hashlib
import math
import re
import struct
import subprocess
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
THEMES = ROOT / "themes"
WIDTH, HEIGHT = 640, 360
OUT_WIDTH, OUT_HEIGHT = 2560, 1440
HEX = re.compile(r'^\s*([a-z0-9_]+)\s*=\s*"#([0-9a-fA-F]{6})"')


def palette(path):
    colors = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        match = HEX.match(line)
        if match:
            colors[match.group(1)] = tuple(int(match.group(2)[i:i + 2], 16) for i in (0, 2, 4))
    for key, fallback in (("background", (24, 24, 32)), ("foreground", (220, 220, 230)),
                          ("accent", (110, 150, 240)), ("bright_accent", (150, 190, 255)),
                          ("darker_background", (14, 14, 20))):
        colors.setdefault(key, colors.get("background", fallback) if key == "darker_background" else fallback)
    return colors


def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def png_bytes(pixels, width, height):
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        raw.extend(pixels[y * width * 3:(y + 1) * width * 3])

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr)
            + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def render(variant, colors, seed):
    bg, dark = colors["background"], colors["darker_background"]
    fg, accent, bright = colors["foreground"], colors["accent"], colors["bright_accent"]
    out = bytearray(WIDTH * HEIGHT * 3)
    phase = (seed % 1000) / 1000.0 * math.tau
    for y in range(HEIGHT):
        v = y / (HEIGHT - 1)
        for x in range(WIDTH):
            u = x / (WIDTH - 1)
            if variant == "fristad-gradient":
                diag = (u * 0.6 + v * 0.4)
                base = mix(dark, bg, diag)
                dx, dy = u - 0.72, v - 0.30
                glow = math.exp(-(dx * dx * 5 + dy * dy * 9)) * 0.55
                base = mix(base, accent, glow)
                dx2, dy2 = u - 0.18, v - 0.82
                glow2 = math.exp(-(dx2 * dx2 * 6 + dy2 * dy2 * 10)) * 0.28
                color = mix(base, bright, glow2)
            elif variant == "fristad-waves":
                wave = 0.5 + 0.5 * math.sin((u * 3.2 + phase) * math.pi + math.sin(v * 5 + phase) * 1.4)
                band = 0.5 + 0.5 * math.sin((v * 7 + wave * 1.8 + phase) * math.pi)
                base = mix(dark, bg, v * 0.7 + wave * 0.3)
                color = mix(base, accent, (band ** 6) * 0.65)
                color = mix(color, fg, (wave ** 12) * 0.18)
            else:  # fristad-grid
                cell = 40
                gx, gy = x // cell, y // cell
                checker = (gx + gy) % 2 == 0
                base = mix(dark, bg, 0.35 + v * 0.5)
                tint = accent if checker else bright
                edge = (x % cell in (0, 1)) or (y % cell in (0, 1))
                block = math.sin((gx * 0.7 + gy * 0.4 + phase)) > 0.55
                color = mix(base, tint, 0.14 if checker else 0.04)
                if block:
                    color = mix(color, tint, 0.28)
                if edge:
                    color = mix(color, fg, 0.08)
            idx = (y * WIDTH + x) * 3
            out[idx:idx + 3] = bytes(color)
    return out


def write_still(target, variant, colors, seed):
    small = target.with_suffix(".tmp.png")
    small.write_bytes(png_bytes(render(variant, colors, seed), WIDTH, HEIGHT))
    subprocess.run(["magick", str(small), "-filter", "Triangle", "-resize",
                    f"{OUT_WIDTH}x{OUT_HEIGHT}", str(target)], check=True)
    small.unlink()


def write_preview(target, colors, theme_name):
    bg = colors["background"]
    fg = colors["foreground"]
    accent = colors["accent"]
    font = subprocess.check_output(["fc-match", "-f", "%{file}", "sans-serif"], text=True).strip()
    hex_fg = "%02x%02x%02x" % fg
    hex_accent = "%02x%02x%02x" % accent
    mark = ROOT / "assets/fristad-mark.png"
    subprocess.run([
        "magick", "-define", "png:exclude-chunk=date,time", "-size", f"{OUT_WIDTH}x{OUT_HEIGHT}", f"xc:#{hex_fg}",
        "-fill", f"#{('%02x%02x%02x' % bg)}", "-draw",
        f"roundrectangle 180,220 2380,1220 48,48",
        "(", str(mark), "-resize", "240x190", ")",
        "-gravity", "center", "-geometry", "+0-190", "-composite",
        "-font", font, "-pointsize", "140", "-fill", f"#{hex_accent}",
        "-gravity", "center", "-annotate", "+0+60", "Fristad",
        "-pointsize", "64", "-fill", f"#{hex_fg}", "-annotate", "+0+220", theme_name,
        str(target),
    ], check=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--theme", help="Limit generation to one theme name")
    parser.add_argument("--preview-only", action="store_true")
    args = parser.parse_args()
    themes = sorted(p for p in THEMES.iterdir() if p.is_dir() and (p / "colors.toml").is_file())
    if args.theme:
        themes = [p for p in themes if p.name == args.theme]
        if not themes:
            parser.error(f"unknown theme: {args.theme}")
    for theme in themes:
        colors = palette(theme / "colors.toml")
        seed = int(hashlib.sha256(theme.name.encode()).hexdigest()[:8], 16)
        backgrounds = theme / "backgrounds"
        backgrounds.mkdir(exist_ok=True)
        if not args.preview_only:
            for variant in ("fristad-gradient", "fristad-waves", "fristad-grid"):
                write_still(backgrounds / f"{variant}.png", variant, colors, seed)
        write_preview(theme / "preview.png", colors, theme.name)
    print(f"processed {len(themes)} themes")


if __name__ == "__main__":
    main()

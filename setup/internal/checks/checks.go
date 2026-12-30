// Package checks inspects the machine before setup changes anything. Each
// check passes, warns (setup can continue), or fails (setup refuses). The
// system is read through Env, so tests point it at a scratch root.
package checks

import (
	"bufio"
	"context"
	"fmt"
	"net"
	"os"
	"path/filepath"
	"strings"
	"time"

	"github.com/HuntedRaven7/Fristad/setup/internal/sys"
)

// DocBase is where the "what to do" text for each check lives.
const DocBase = "https://github.com/HuntedRaven7/Fristad/blob/main/docs/setup.md"

type Status int

const (
	Pass Status = iota
	Warn
	Fail
)

func (s Status) String() string { return [...]string{"ok", "warn", "fail"}[s] }

// Result is the outcome of one check.
type Result struct {
	ID     string
	Title  string
	Status Status
	Detail string
	Doc    string
}

// Env is everything the checks read from the machine.
type Env struct {
	Root          string // filesystem root, "/" outside tests
	GOARCH        string
	EUID          int
	Runner        sys.Runner
	Dial          func(ctx context.Context, addr string) error
	FreeBytes     func(path string) (uint64, error)
	Hosts         []string // host:port pairs; setup needs at least one reachable
	MinFreeBytes  uint64
	WarnFreeBytes uint64
}

// Default returns the Env for the running machine.
func Default(euid int, goarch string, runner sys.Runner) Env {
	return Env{
		Root:   "/",
		GOARCH: goarch,
		EUID:   euid,
		Runner: runner,
		Dial: func(ctx context.Context, addr string) error {
			d := net.Dialer{Timeout: 5 * time.Second}
			c, err := d.DialContext(ctx, "tcp", addr)
			if err != nil {
				return err
			}
			return c.Close()
		},
		FreeBytes:     freeBytes,
		Hosts:         []string{"edward.tarxz.zip:443", "geo.mirror.pkgbuild.com:443"},
		MinFreeBytes:  10 << 30,
		WarnFreeBytes: 20 << 30,
	}
}

// Run executes every check in display order.
func Run(ctx context.Context, e Env) []Result {
	return []Result{
		e.arch(), e.platform(), e.rootFS(), e.snapper(), e.bootloader(),
		e.network(ctx), e.disk(), e.sudo(ctx),
	}
}

// Blocked reports whether any check failed.
func Blocked(rs []Result) bool {
	for _, r := range rs {
		if r.Status == Fail {
			return true
		}
	}
	return false
}

func (e Env) path(p string) string { return filepath.Join(e.Root, p) }

func result(id, title string, s Status, detail string) Result {
	return Result{ID: id, Title: title, Status: s, Detail: detail, Doc: DocBase + "#" + id}
}

func (e Env) arch() Result {
	const title = "Arch Linux"
	id := OSReleaseID(readFile(e.path("etc/os-release")))
	if id != "arch" {
		return result("arch", title, Fail, fmt.Sprintf("this is %q; Fristad installs on Arch Linux only", orUnknown(id)))
	}
	return result("arch", title, Pass, "Arch Linux detected")
}

func (e Env) platform() Result {
	const title = "x86_64"
	if e.GOARCH != "amd64" {
		return result("platform", title, Fail, "this setup supports x86_64 machines only")
	}
	if _, err := os.Stat(e.path("sys/firmware/efi")); err != nil {
		return result("platform", title, Fail, "not booted in UEFI mode")
	}
	return result("platform", title, Pass, "x86_64, booted in UEFI mode")
}

func (e Env) rootFS() Result {
	const title = "btrfs root"
	fs := RootFSType(readFile(e.path("proc/self/mountinfo")))
	if fs != "btrfs" {
		return result("filesystem", title, Fail, fmt.Sprintf("the root filesystem is %q; Fristad needs btrfs for Snapper snapshots", orUnknown(fs)))
	}
	return result("filesystem", title, Pass, "root is btrfs")
}

func (e Env) snapper() Result {
	const title = "Snapper"
	if _, err := os.Stat(e.path("etc/snapper/configs/root")); err == nil {
		return result("snapper", title, Pass, "Snapper root config present")
	}
	return result("snapper", title, Warn, "no Snapper root config yet; setup creates it, but the btrfs subvolume layout from the guide makes rollback work")
}

var espCandidates = []string{"boot", "efi", "boot/efi"}

// Bootloader returns "systemd-boot", "grub", "limine" or "" for the ESP at
// root; uki reports whether a unified kernel image sits in EFI/Linux.
func Bootloader(root string) (loader string, uki bool) {
	for _, esp := range espCandidates {
		base := filepath.Join(root, esp, "EFI")
		switch {
		case exists(filepath.Join(base, "systemd", "systemd-bootx64.efi")):
			loader = "systemd-boot"
		case exists(filepath.Join(base, "GRUB")), exists(filepath.Join(base, "grub")):
			if loader == "" {
				loader = "grub"
			}
		case exists(filepath.Join(base, "limine")), exists(filepath.Join(base, "BOOT", "limine.conf")):
			if loader == "" {
				loader = "limine"
			}
		}
		if m, _ := filepath.Glob(filepath.Join(base, "Linux", "*.efi")); len(m) > 0 {
			uki = true
		}
	}
	return loader, uki
}

func (e Env) bootloader() Result {
	const title = "Bootloader"
	loader, uki := Bootloader(e.Root)
	switch {
	case loader == "grub":
		return result("bootloader", title, Fail, "GRUB found; Fristad needs systemd-boot with unified kernel images")
	case loader == "systemd-boot" && uki:
		return result("bootloader", title, Pass, "systemd-boot with unified kernel images")
	case loader == "systemd-boot":
		return result("bootloader", title, Warn, "systemd-boot found without unified kernel images in EFI/Linux")
	case loader == "limine":
		return result("bootloader", title, Warn, "Limine found; supported, but the guide installs systemd-boot")
	}
	return result("bootloader", title, Warn, "could not identify the bootloader")
}

func (e Env) network(ctx context.Context) Result {
	const title = "Network"
	var errs []string
	ok := 0
	for _, h := range e.Hosts {
		if err := e.Dial(ctx, h); err != nil {
			errs = append(errs, fmt.Sprintf("%s: %v", h, err))
		} else {
			ok++
		}
	}
	switch {
	case ok == len(e.Hosts):
		return result("network", title, Pass, "package servers reachable")
	case ok == 0:
		return result("network", title, Fail, "no package server reachable ("+strings.Join(errs, "; ")+")")
	}
	return result("network", title, Warn, "some servers unreachable: "+strings.Join(errs, "; "))
}

func (e Env) disk() Result {
	const title = "Disk space"
	free, err := e.FreeBytes(e.path("/"))
	if err != nil {
		return result("disk", title, Warn, "could not read free space: "+err.Error())
	}
	gib := func(b uint64) float64 { return float64(b) / (1 << 30) }
	switch {
	case free < e.MinFreeBytes:
		return result("disk", title, Fail, fmt.Sprintf("%.1f GiB free; setup needs at least %.0f GiB", gib(free), gib(e.MinFreeBytes)))
	case free < e.WarnFreeBytes:
		return result("disk", title, Warn, fmt.Sprintf("%.1f GiB free; %.0f GiB or more leaves room for snapshots", gib(free), gib(e.WarnFreeBytes)))
	}
	return result("disk", title, Pass, fmt.Sprintf("%.1f GiB free", gib(free)))
}

func (e Env) sudo(ctx context.Context) Result {
	const title = "Sudo"
	if e.EUID == 0 {
		return result("sudo", title, Fail, "running as root; run setup as your owner user, which needs sudo")
	}
	if _, err := e.Runner.Output(ctx, "sudo", "-n", "true"); err != nil {
		return result("sudo", title, Fail, "sudo is not usable without a password prompt; add your user to the wheel group and authenticate")
	}
	return result("sudo", title, Pass, "sudo works")
}

// OSReleaseID returns the ID= value of an os-release file.
func OSReleaseID(content string) string {
	sc := bufio.NewScanner(strings.NewReader(content))
	for sc.Scan() {
		if v, ok := strings.CutPrefix(sc.Text(), "ID="); ok {
			return strings.Trim(v, `"'`)
		}
	}
	return ""
}

// RootFSType returns the filesystem type of the mount at "/" from
// /proc/self/mountinfo content; the last mount at "/" wins.
func RootFSType(mountinfo string) string {
	fs := ""
	sc := bufio.NewScanner(strings.NewReader(mountinfo))
	for sc.Scan() {
		left, right, ok := strings.Cut(sc.Text(), " - ")
		if !ok {
			continue
		}
		f := strings.Fields(left)
		g := strings.Fields(right)
		if len(f) > 4 && f[4] == "/" && len(g) > 0 {
			fs = g[0]
		}
	}
	return fs
}

func readFile(p string) string {
	b, _ := os.ReadFile(p)
	return string(b)
}

func exists(p string) bool {
	_, err := os.Stat(p)
	return err == nil
}

func orUnknown(s string) string {
	if s == "" {
		return "unknown"
	}
	return s
}

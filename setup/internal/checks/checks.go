// Package checks inspects the live ISO environment before the installer
// changes anything. Each check passes, warns (install can continue), or
// fails (installer refuses). Network is deliberately not checked: the
// image is embedded in the ISO and installation is offline.
package checks

import (
	"bufio"
	"context"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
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

// Env is everything the checks read from the live system.
type Env struct {
	Root       string // filesystem root, "/" outside tests
	GOARCH     string
	EUID       int
	ImagesDir  string // embedded images dir in the ISO
	ImageCount int    // embedded images discovered
	DiskCount  int    // candidate whole disks discovered
	LookPath   func(string) (string, error)
}

// Tools the install plan shells out to; all must ship in the ISO.
var Tools = []string{"podman", "sgdisk", "cryptsetup", "mkfs.btrfs", "mkfs.vfat", "lsblk", "blkid", "systemd-cryptenroll", "useradd", "chpasswd"}

// Default returns the Env for the running live system.
func Default(euid int, goarch, imagesDir string, imageCount, diskCount int) Env {
	return Env{
		Root: "/", GOARCH: goarch, EUID: euid,
		ImagesDir: imagesDir, ImageCount: imageCount, DiskCount: diskCount,
		LookPath: exec.LookPath,
	}
}

// Run executes every check in display order.
func Run(ctx context.Context, e Env) []Result {
	return []Result{
		e.platform(), e.root(), e.embedded(), e.disks(), e.tools(), e.tpm(),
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

func (e Env) platform() Result {
	const title = "x86_64 UEFI"
	if e.GOARCH != "amd64" {
		return result("platform", title, Fail, "this installer supports x86_64 machines only")
	}
	if _, err := os.Stat(e.path("sys/firmware/efi")); err != nil {
		return result("platform", title, Fail, "not booted in UEFI mode; disable CSM/legacy boot and boot the ISO via UEFI")
	}
	return result("platform", title, Pass, "x86_64, booted in UEFI mode")
}

func (e Env) root() Result {
	const title = "Live installer"
	if e.EUID != 0 {
		return result("root", title, Fail, "the installer must run as root from the Fristad live ISO; it partitions a whole disk")
	}
	return result("root", title, Pass, "running as root in the live environment")
}

func (e Env) embedded() Result {
	const title = "Embedded image (offline)"
	if e.ImageCount == 0 {
		return result("embedded", title, Fail, fmt.Sprintf("no bootc image embedded in %s; this ISO cannot install offline", e.ImagesDir))
	}
	return result("embedded", title, Pass, fmt.Sprintf("%d image(s) embedded; no network needed", e.ImageCount))
}

func (e Env) disks() Result {
	const title = "Target disk"
	if e.DiskCount == 0 {
		return result("disk", title, Fail, "no installable whole disk found (need >=32 GiB, not the live medium)")
	}
	return result("disk", title, Pass, fmt.Sprintf("%d candidate disk(s); whole disk will be erased", e.DiskCount))
}

func (e Env) tools() Result {
	const title = "Installer tools"
	var missing []string
	for _, t := range Tools {
		if _, err := e.LookPath(t); err != nil {
			missing = append(missing, t)
		}
	}
	if len(missing) > 0 {
		return result("tools", title, Fail, "missing from live ISO: "+strings.Join(missing, ", "))
	}
	return result("tools", title, Pass, "podman, partitioning, LUKS and account tools present")
}

func (e Env) tpm() Result {
	const title = "TPM2 (optional)"
	if _, err := os.Stat(e.path("dev/tpmrm0")); err == nil {
		return result("tpm", title, Pass, "TPM2 device present; optional LUKS auto-unlock available")
	}
	return result("tpm", title, Warn, "no TPM2 device; LUKS passphrase unlock still works")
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

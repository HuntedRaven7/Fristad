package steps

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strconv"
	"strings"

	"github.com/HuntedRaven7/Fristad/setup/internal/choices"
	"github.com/HuntedRaven7/Fristad/setup/internal/disks"
	"github.com/HuntedRaven7/Fristad/setup/internal/images"
	"github.com/HuntedRaven7/Fristad/setup/internal/sys"
)

// SigningKeyFingerprint is retained for bootstrap verification history.
// The installer itself verifies embedded images by manifest SHA-256.
const SigningKeyFingerprint = "652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7"

// Secrets are collected in the TUI and held in memory only. They are
// never written to the state file, choices handoff, or log; they reach
// cryptsetup/chpasswd/systemd-cryptenroll over stdin or a 0600 key file.
type Secrets struct {
	UserPassword   string
	LUKSPassphrase string
}

// Validate checks secret presence/strength for the chosen options.
func (s Secrets) Validate(c choices.Choices) error {
	if len(s.UserPassword) < 8 {
		return fmt.Errorf("user password must be at least 8 characters")
	}
	if c.LUKS && len(s.LUKSPassphrase) < 8 {
		return fmt.Errorf("LUKS passphrase must be at least 8 characters")
	}
	return nil
}

// Env is what the install steps need from the live system.
type Env struct {
	Runner     sys.Runner
	ImagesDir  string
	Embedded   []images.Embedded
	TargetRoot string // mount point for the new root, /mnt/fristad
	Secrets    Secrets
	// RecoveryKey receives the generated recovery key for display on
	// the done page. It is never logged or persisted.
	RecoveryKey *string
	// Retained for caller compatibility; the installer never uses them.
	User, StateDir, PacmanConf, PacmanLock, TempDir, KeyURL, KeyFPR string
	Fetcher                                                         sys.Fetcher
}

// ImageRef is the registry reference the installed system updates from.
func ImageRef(c choices.Choices) string {
	return "ghcr.io/huntedraven7/" + c.Variant + ":" + c.Channel
}

const luksName = "fristad-root"

// Plan returns the ordered whole-disk install steps. Decisions (Edward,
// 2026-12-31): live ISO, offline embedded image, whole disk only in v1,
// LUKS default on with optional TPM2/recovery key, variant/channel
// picker limited to embedded images, user/locale/timezone/keyboard in
// the TUI. bootc install runs from the embedded image itself (podman,
// --privileged) against a manually partitioned LUKS/btrfs layout, which
// is the layout bootc documents for passphrase LUKS: to-disk only offers
// direct or TPM2-bound setup.
func Plan(env Env, c choices.Choices) []Step {
	if env.TargetRoot == "" {
		env.TargetRoot = "/mnt/fristad"
	}
	esp := disks.PartitionPath(c.Disk, 1)
	rootPart := disks.PartitionPath(c.Disk, 2)
	rootDev := rootPart
	if c.LUKS {
		rootDev = "/dev/mapper/" + luksName
	}
	embedded, _ := images.Find(env.Embedded, c.Variant, c.Channel)
	ref := ImageRef(c)
	run := func(ctx context.Context, log io.Writer, name string, args ...string) error {
		return env.Runner.Run(ctx, log, name, args...)
	}

	plan := []Step{
		{
			ID:    "verify-embedded",
			Title: "Verify embedded image " + ref + " (offline)",
			Run: func(ctx context.Context, log io.Writer) error {
				if embedded.File == "" {
					return fmt.Errorf("%s is not embedded in this ISO; installation is offline and will not pull it", ref)
				}
				f, err := os.Open(embedded.Path(env.ImagesDir))
				if err != nil {
					return err
				}
				defer f.Close()
				if embedded.SHA256 == "" {
					fmt.Fprintf(log, "warning: manifest has no SHA-256 for %s\n", embedded.File)
					return nil
				}
				h := sha256.New()
				if _, err := io.Copy(h, f); err != nil {
					return err
				}
				if got := hex.EncodeToString(h.Sum(nil)); got != embedded.SHA256 {
					return fmt.Errorf("embedded image %s SHA-256 mismatch (got %s)", embedded.File, got)
				}
				fmt.Fprintf(log, "embedded image %s verified\n", embedded.File)
				return nil
			},
		},
		{
			ID:    "partition",
			Title: "Erase " + c.Disk + " and partition (2 GiB ESP + root)",
			Run: func(ctx context.Context, log io.Writer) error {
				for _, args := range [][]string{
					{"--zap-all", c.Disk},
					{"-n", "1:0:+2GiB", "-t", "1:ef00", "-c", "1:ESP", c.Disk},
					{"-n", "2:0:0", "-t", "2:8304", "-c", "2:fristad-root", c.Disk},
				} {
					if err := run(ctx, log, "sgdisk", args...); err != nil {
						return err
					}
				}
				_ = run(ctx, log, "partprobe", c.Disk)
				_ = run(ctx, log, "udevadm", "settle")
				return run(ctx, log, "mkfs.vfat", "-F", "32", "-n", "ESP", esp)
			},
		},
	}
	if c.LUKS {
		plan = append(plan, Step{
			ID:    "encrypt",
			Title: "LUKS2-encrypt the root partition",
			Run: func(ctx context.Context, log io.Writer) error {
				pass := env.Secrets.LUKSPassphrase + "\n"
				if err := env.Runner.RunInput(ctx, log, pass, "cryptsetup", "luksFormat", "--type", "luks2", "--batch-mode", rootPart); err != nil {
					return err
				}
				return env.Runner.RunInput(ctx, log, pass, "cryptsetup", "open", rootPart, luksName)
			},
		})
	}
	plan = append(plan,
		Step{
			ID:    "format-mount",
			Title: "Format btrfs root and mount target",
			Run: func(ctx context.Context, log io.Writer) error {
				if err := run(ctx, log, "mkfs.btrfs", "-f", "-L", "fristad", rootDev); err != nil {
					return err
				}
				if err := os.MkdirAll(env.TargetRoot, 0o755); err != nil {
					return err
				}
				if err := run(ctx, log, "mount", rootDev, env.TargetRoot); err != nil {
					return err
				}
				if err := os.MkdirAll(filepath.Join(env.TargetRoot, "boot", "efi"), 0o755); err != nil {
					return err
				}
				return run(ctx, log, "mount", esp, filepath.Join(env.TargetRoot, "boot", "efi"))
			},
		},
		Step{
			ID:    "bootc-install",
			Title: "Install " + ref + " with bootc (from embedded image)",
			Run: func(ctx context.Context, log io.Writer) error {
				// Load the embedded archive into local podman storage,
				// then run bootc from that image: bootc install must
				// run from the image being installed. --skip-fetch-check
				// keeps it offline; updates follow --target-imgref.
				if err := run(ctx, log, "podman", "load", "-i", embedded.Path(env.ImagesDir)); err != nil {
					return err
				}
				rootUUID, err := blkid(env, ctx, rootDev)
				if err != nil {
					return err
				}
				espUUID, err := blkid(env, ctx, esp)
				if err != nil {
					return err
				}
				args := []string{
					"run", "--rm", "--privileged", "--pid=host", "--ipc=host",
					"--security-opt", "label=type:unconfined_t",
					"-v", "/dev:/dev",
					"-v", "/var/lib/containers:/var/lib/containers",
					"-v", env.TargetRoot + ":/target",
					ref, "bootc", "install", "to-filesystem",
					"--target-imgref", ref,
					"--skip-fetch-check",
					"--composefs-backend",
					"--boot-mount-spec", "UUID=" + espUUID,
					"--karg", "root=UUID=" + rootUUID,
				}
				if c.LUKS {
					luksUUID, err := blkid(env, ctx, rootPart)
					if err != nil {
						return err
					}
					args = append(args, "--karg", "rd.luks.name="+luksUUID+"="+luksName)
				}
				args = append(args, "/target")
				return run(ctx, log, "podman", args...)
			},
		},
		Step{
			ID:    "configure",
			Title: "Create user " + c.Username + ", hostname, locale, timezone, keyboard",
			Run: func(ctx context.Context, log io.Writer) error {
				return configure(ctx, log, env, c)
			},
		},
	)
	if c.LUKS && c.TPM2 {
		plan = append(plan, Step{
			ID:    "tpm2",
			Title: "Enroll TPM2 LUKS auto-unlock",
			Run: func(ctx context.Context, log io.Writer) error {
				return cryptenroll(ctx, log, env, rootPart, "--tpm2-device=auto")
			},
		})
	}
	if c.LUKS && c.RecoveryKey {
		plan = append(plan, Step{
			ID:    "recovery-key",
			Title: "Generate LUKS recovery key",
			Run: func(ctx context.Context, log io.Writer) error {
				key, err := enrollRecoveryKey(ctx, env, rootPart)
				if err != nil {
					return err
				}
				if env.RecoveryKey != nil {
					*env.RecoveryKey = key
				}
				fmt.Fprintln(log, "recovery key generated (shown on the final page, not logged)")
				return nil
			},
		})
	}
	plan = append(plan, Step{
		ID:    "finish",
		Title: "Sync and unmount",
		Run: func(ctx context.Context, log io.Writer) error {
			_ = run(ctx, log, "sync")
			if err := run(ctx, log, "umount", "-R", env.TargetRoot); err != nil {
				return err
			}
			if c.LUKS {
				return run(ctx, log, "cryptsetup", "close", luksName)
			}
			return nil
		},
	})
	return plan
}

func blkid(env Env, ctx context.Context, dev string) (string, error) {
	out, err := env.Runner.Output(ctx, "blkid", "-s", "UUID", "-o", "value", dev)
	if err != nil {
		return "", err
	}
	uuid := strings.TrimSpace(string(out))
	if uuid == "" {
		return "", fmt.Errorf("no UUID for %s", dev)
	}
	return uuid, nil
}

// configure writes identity into the installed deployment through
// TargetRoot/etc and TargetRoot/var/home, the writable parts bootc
// exposes on the target sysroot.
func configure(ctx context.Context, log io.Writer, env Env, c choices.Choices) error {
	etc := filepath.Join(env.TargetRoot, "etc")
	if err := os.MkdirAll(etc, 0o755); err != nil {
		return err
	}
	files := map[string]string{
		"hostname":      c.Hostname + "\n",
		"locale.conf":   "LANG=" + c.Locale + "\n",
		"vconsole.conf": "KEYMAP=" + c.Keymap + "\nFONT=ter-v22n\n",
	}
	for name, content := range files {
		if err := os.WriteFile(filepath.Join(etc, name), []byte(content), 0o644); err != nil {
			return err
		}
	}
	localtime := filepath.Join(etc, "localtime")
	_ = os.Remove(localtime)
	if err := os.Symlink(filepath.Join("..", "usr", "share", "zoneinfo", c.Timezone), localtime); err != nil {
		return err
	}
	if err := env.Runner.Run(ctx, log, "useradd", "--root", env.TargetRoot,
		"-m", "-G", "wheel", "-s", "/bin/bash", c.Username); err != nil {
		return err
	}
	if err := env.Runner.RunInput(ctx, log, c.Username+":"+env.Secrets.UserPassword+"\n",
		"chpasswd", "--root", env.TargetRoot); err != nil {
		return err
	}
	home := filepath.Join(env.TargetRoot, "var", "home", c.Username)
	stateDir := filepath.Join(home, ".local", "state", "fristad", "setup")
	if err := os.MkdirAll(stateDir, 0o700); err != nil {
		home = filepath.Join(env.TargetRoot, "home", c.Username)
		stateDir = filepath.Join(home, ".local", "state", "fristad", "setup")
		if err := os.MkdirAll(stateDir, 0o700); err != nil {
			return err
		}
	}
	if err := os.WriteFile(filepath.Join(stateDir, "choices.toml"), []byte(c.Handoff()), 0o600); err != nil {
		return err
	}
	if uid, gid, ok := passwdIDs(filepath.Join(etc, "passwd"), c.Username); ok {
		_ = filepath.Walk(filepath.Join(home, ".local"), func(p string, _ os.FileInfo, err error) error {
			if err == nil {
				_ = os.Chown(p, uid, gid)
			}
			return nil
		})
	}
	fmt.Fprintf(log, "configured %s@%s (%s, %s, %s)\n", c.Username, c.Hostname, c.Locale, c.Timezone, c.Keymap)
	return nil
}

func passwdIDs(path, user string) (int, int, bool) {
	data, err := os.ReadFile(path)
	if err != nil {
		return 0, 0, false
	}
	for _, line := range strings.Split(string(data), "\n") {
		f := strings.Split(line, ":")
		if len(f) >= 4 && f[0] == user {
			uid, err1 := strconv.Atoi(f[2])
			gid, err2 := strconv.Atoi(f[3])
			return uid, gid, err1 == nil && err2 == nil
		}
	}
	return 0, 0, false
}

// cryptenroll runs systemd-cryptenroll with the LUKS passphrase in a
// 0600 key file on tmpfs, removed immediately after.
func cryptenroll(ctx context.Context, log io.Writer, env Env, rootPart string, extra ...string) error {
	keyFile, cleanup, err := writeKeyFile(env.Secrets.LUKSPassphrase)
	if err != nil {
		return err
	}
	defer cleanup()
	args := append([]string{"--unlock-key-file=" + keyFile}, extra...)
	args = append(args, rootPart)
	return env.Runner.Run(ctx, log, "systemd-cryptenroll", args...)
}

func enrollRecoveryKey(ctx context.Context, env Env, rootPart string) (string, error) {
	keyFile, cleanup, err := writeKeyFile(env.Secrets.LUKSPassphrase)
	if err != nil {
		return "", err
	}
	defer cleanup()
	out, err := env.Runner.Output(ctx, "systemd-cryptenroll",
		"--unlock-key-file="+keyFile, "--recovery-key", rootPart)
	if err != nil {
		return "", err
	}
	return ParseRecoveryKey(string(out))
}

// ParseRecoveryKey extracts the grouped recovery key from
// systemd-cryptenroll output.
func ParseRecoveryKey(out string) (string, error) {
	for _, line := range strings.Split(out, "\n") {
		line = strings.TrimSpace(line)
		parts := strings.Split(line, "-")
		if len(parts) == 8 {
			ok := true
			for _, p := range parts {
				if len(p) != 8 {
					ok = false
				}
			}
			if ok {
				return line, nil
			}
		}
	}
	return "", fmt.Errorf("could not parse recovery key from systemd-cryptenroll output")
}

func writeKeyFile(secret string) (string, func(), error) {
	f, err := os.CreateTemp("/run", "fristad-luks-*")
	if err != nil {
		f, err = os.CreateTemp("", "fristad-luks-*")
		if err != nil {
			return "", nil, err
		}
	}
	if err := f.Chmod(0o600); err != nil {
		f.Close()
		return "", nil, err
	}
	if _, err := f.WriteString(secret); err != nil {
		f.Close()
		return "", nil, err
	}
	name := f.Name()
	return name, func() { _ = os.Remove(name) }, f.Close()
}

// ParseFingerprints extracts primary-key fingerprints from
// `gpg --show-keys --with-colons` output (bootstrap verification).
func ParseFingerprints(out string) []string {
	var fprs []string
	wantFPR := false
	for _, line := range strings.Split(out, "\n") {
		f := strings.Split(line, ":")
		switch f[0] {
		case "pub":
			wantFPR = true
		case "sub":
			wantFPR = false
		case "fpr":
			if wantFPR && len(f) > 9 {
				fprs = append(fprs, f[9])
				wantFPR = false
			}
		}
	}
	return fprs
}

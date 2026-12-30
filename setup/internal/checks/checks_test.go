package checks

import (
	"context"
	"errors"
	"io"
	"os"
	"path/filepath"
	"testing"
)

type okRunner struct{}

func (okRunner) Run(context.Context, io.Writer, string, ...string) error { return nil }
func (okRunner) Output(context.Context, string, ...string) ([]byte, error) {
	return nil, nil
}

type failRunner struct{ okRunner }

func (failRunner) Output(context.Context, string, ...string) ([]byte, error) {
	return nil, errors.New("password required")
}

func TestOSReleaseID(t *testing.T) {
	if got := OSReleaseID("NAME=\"Arch Linux\"\nID=arch\n"); got != "arch" {
		t.Fatalf("got %q", got)
	}
	if got := OSReleaseID("ID_LIKE=arch\nID=\"endeavouros\"\n"); got != "endeavouros" {
		t.Fatalf("got %q", got)
	}
}

func TestRootFSTypeTakesTheRootMount(t *testing.T) {
	mi := `22 1 0:21 / /sys rw - sysfs sysfs rw
30 1 0:27 /@ / rw,relatime - btrfs /dev/mapper/root rw
31 30 0:28 / /home rw - ext4 /dev/sda3 rw
`
	if got := RootFSType(mi); got != "btrfs" {
		t.Fatalf("got %q", got)
	}
	if got := RootFSType("garbage"); got != "" {
		t.Fatalf("got %q", got)
	}
}

func scratch(t *testing.T, files map[string]string) string {
	t.Helper()
	root := t.TempDir()
	for name, content := range files {
		p := filepath.Join(root, name)
		if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(p, []byte(content), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	return root
}

func TestBootloaderDetection(t *testing.T) {
	cases := map[string]struct {
		files  map[string]string
		loader string
		uki    bool
	}{
		"systemd-boot+uki": {map[string]string{"boot/EFI/systemd/systemd-bootx64.efi": "x", "boot/EFI/Linux/arch.efi": "x"}, "systemd-boot", true},
		"systemd-boot":     {map[string]string{"efi/EFI/systemd/systemd-bootx64.efi": "x"}, "systemd-boot", false},
		"grub":             {map[string]string{"boot/EFI/GRUB/grubx64.efi": "x"}, "grub", false},
		"none":             {map[string]string{"boot/vmlinuz": "x"}, "", false},
	}
	for name, c := range cases {
		loader, uki := Bootloader(scratch(t, c.files))
		if loader != c.loader || uki != c.uki {
			t.Errorf("%s: got %q/%v want %q/%v", name, loader, uki, c.loader, c.uki)
		}
	}
}

func goodEnv(t *testing.T) Env {
	root := scratch(t, map[string]string{
		"etc/os-release":                       "ID=arch\n",
		"proc/self/mountinfo":                  "30 1 0:27 /@ / rw - btrfs /dev/sda2 rw\n",
		"sys/firmware/efi/.keep":               "",
		"etc/snapper/configs/root":             "",
		"boot/EFI/systemd/systemd-bootx64.efi": "x",
		"boot/EFI/Linux/arch.efi":              "x",
	})
	return Env{
		Root: root, GOARCH: "amd64", EUID: 1000, Runner: okRunner{},
		Dial:      func(context.Context, string) error { return nil },
		FreeBytes: func(string) (uint64, error) { return 50 << 30, nil },
		Hosts:     []string{"a:443", "b:443"}, MinFreeBytes: 10 << 30, WarnFreeBytes: 20 << 30,
	}
}

func byID(rs []Result, id string) Result {
	for _, r := range rs {
		if r.ID == id {
			return r
		}
	}
	return Result{}
}

func TestHealthyMachinePasses(t *testing.T) {
	rs := Run(context.Background(), goodEnv(t))
	for _, r := range rs {
		if r.Status != Pass {
			t.Errorf("%s: %v %s", r.ID, r.Status, r.Detail)
		}
	}
	if Blocked(rs) {
		t.Fatal("healthy machine blocked")
	}
}

func TestRefusals(t *testing.T) {
	cases := map[string]func(*Env){
		"arch": func(e *Env) { os.WriteFile(filepath.Join(e.Root, "etc/os-release"), []byte("ID=ubuntu\n"), 0o644) },
		"filesystem": func(e *Env) {
			os.WriteFile(filepath.Join(e.Root, "proc/self/mountinfo"), []byte("30 1 0:27 / / rw - ext4 /dev/sda2 rw\n"), 0o644)
		},
		"platform": func(e *Env) { e.GOARCH = "arm64" },
		"network":  func(e *Env) { e.Dial = func(context.Context, string) error { return errors.New("down") } },
		"disk":     func(e *Env) { e.FreeBytes = func(string) (uint64, error) { return 2 << 30, nil } },
		"sudo":     func(e *Env) { e.Runner = failRunner{} },
		"bootloader": func(e *Env) {
			os.Remove(filepath.Join(e.Root, "boot/EFI/systemd/systemd-bootx64.efi"))
			os.MkdirAll(filepath.Join(e.Root, "boot/EFI/GRUB"), 0o755)
		},
	}
	for id, mutate := range cases {
		e := goodEnv(t)
		mutate(&e)
		rs := Run(context.Background(), e)
		if got := byID(rs, id); got.Status != Fail {
			t.Errorf("%s: want Fail, got %v (%s)", id, got.Status, got.Detail)
		}
		if !Blocked(rs) {
			t.Errorf("%s: setup not blocked", id)
		}
	}
}

func TestRootUserRefused(t *testing.T) {
	e := goodEnv(t)
	e.EUID = 0
	if got := byID(Run(context.Background(), e), "sudo"); got.Status != Fail {
		t.Fatalf("got %v", got.Status)
	}
}

func TestWarningsDoNotBlock(t *testing.T) {
	e := goodEnv(t)
	os.Remove(filepath.Join(e.Root, "etc/snapper/configs/root"))
	e.FreeBytes = func(string) (uint64, error) { return 15 << 30, nil }
	n := 0
	e.Dial = func(context.Context, string) error {
		n++
		if n == 1 {
			return errors.New("down")
		}
		return nil
	}
	rs := Run(context.Background(), e)
	for _, id := range []string{"snapper", "disk", "network"} {
		if got := byID(rs, id); got.Status != Warn {
			t.Errorf("%s: want Warn, got %v", id, got.Status)
		}
	}
	if Blocked(rs) {
		t.Fatal("warnings blocked setup")
	}
}

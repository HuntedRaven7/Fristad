package checks

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"testing"
)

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

func goodEnv(t *testing.T) Env {
	root := scratch(t, map[string]string{
		"sys/firmware/efi/.keep": "",
		"dev/tpmrm0":             "",
	})
	return Env{
		Root: root, GOARCH: "amd64", EUID: 0,
		ImagesDir: "/opt/fristad/images", ImageCount: 2, DiskCount: 1,
		LookPath: func(string) (string, error) { return "/usr/bin/x", nil },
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

func TestHealthyLiveISOPasses(t *testing.T) {
	rs := Run(context.Background(), goodEnv(t))
	for _, r := range rs {
		if r.Status != Pass {
			t.Errorf("%s: %v %s", r.ID, r.Status, r.Detail)
		}
	}
	if Blocked(rs) {
		t.Fatal("healthy live ISO blocked")
	}
}

func TestRefusals(t *testing.T) {
	cases := map[string]func(*Env){
		"platform": func(e *Env) { e.GOARCH = "arm64" },
		"root":     func(e *Env) { e.EUID = 1000 },
		"embedded": func(e *Env) { e.ImageCount = 0 },
		"disk":     func(e *Env) { e.DiskCount = 0 },
		"tools":    func(e *Env) { e.LookPath = func(string) (string, error) { return "", errors.New("missing") } },
	}
	for id, mutate := range cases {
		e := goodEnv(t)
		mutate(&e)
		rs := Run(context.Background(), e)
		if got := byID(rs, id); got.Status != Fail {
			t.Errorf("%s: want Fail, got %v (%s)", id, got.Status, got.Detail)
		}
		if !Blocked(rs) {
			t.Errorf("%s: installer not blocked", id)
		}
	}
}

func TestMissingTPMWarnsOnly(t *testing.T) {
	e := goodEnv(t)
	os.Remove(filepath.Join(e.Root, "dev/tpmrm0"))
	rs := Run(context.Background(), e)
	if got := byID(rs, "tpm"); got.Status != Warn {
		t.Fatalf("want Warn, got %v", got.Status)
	}
	if Blocked(rs) {
		t.Fatal("missing TPM blocked installer")
	}
}

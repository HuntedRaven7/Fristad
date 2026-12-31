package steps

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"io"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/HuntedRaven7/Fristad/setup/internal/choices"
	"github.com/HuntedRaven7/Fristad/setup/internal/images"
)

func TestParseFingerprintsIgnoresSubkeys(t *testing.T) {
	out := "pub:-:255:22:AAAA:1::-:::scESC:::::ed25519:::0:\nfpr:::::::::" + SigningKeyFingerprint + ":\nsub:-:255:18:BBBB:1::::::e:::::cv25519::\nfpr:::::::::DEADBEEF:\n"
	got := ParseFingerprints(out)
	if len(got) != 1 || got[0] != SigningKeyFingerprint {
		t.Fatalf("got %v", got)
	}
}

type fakeRunner struct {
	calls  []string
	stdins []string
}

func (f *fakeRunner) Run(_ context.Context, _ io.Writer, name string, args ...string) error {
	f.calls = append(f.calls, name+" "+strings.Join(args, " "))
	return nil
}

func (f *fakeRunner) RunInput(_ context.Context, _ io.Writer, stdin string, name string, args ...string) error {
	f.calls = append(f.calls, name+" "+strings.Join(args, " "))
	f.stdins = append(f.stdins, stdin)
	return nil
}

func (f *fakeRunner) Output(_ context.Context, name string, args ...string) ([]byte, error) {
	call := name + " " + strings.Join(args, " ")
	f.calls = append(f.calls, call)
	switch {
	case strings.HasPrefix(call, "blkid"):
		return []byte("11111111-2222-3333-4444-555555555555\n"), nil
	case strings.Contains(call, "--recovery-key"):
		return []byte("Recovery key:\nABCD1234-EFGH5678-IJKL9012-MNOP3456-QRST7890-UVWX1234-YZAB5678-CDEF9012\n"), nil
	}
	return nil, nil
}

func (f *fakeRunner) OutputInput(ctx context.Context, stdin string, name string, args ...string) ([]byte, error) {
	f.stdins = append(f.stdins, stdin)
	return f.Output(ctx, name, args...)
}

func testChoices() choices.Choices {
	c := choices.Default()
	c.Disk = "/dev/nvme0n1"
	c.Variant, c.Channel = "fristad-gaming", "testing"
	c.TPM2, c.RecoveryKey = true, true
	return c
}

func testEnv(t *testing.T, r *fakeRunner) Env {
	t.Helper()
	dir := t.TempDir()
	img := filepath.Join(dir, "fristad-gaming_testing.oci")
	if err := os.WriteFile(img, []byte("fake-oci"), 0o644); err != nil {
		t.Fatal(err)
	}
	sum := sha256.Sum256([]byte("fake-oci"))
	return Env{
		Runner: r, ImagesDir: dir, TargetRoot: filepath.Join(dir, "target"),
		Embedded: []images.Embedded{{Variant: "fristad-gaming", Channel: "testing",
			File: "fristad-gaming_testing.oci", SHA256: hex.EncodeToString(sum[:])}},
		Secrets: Secrets{UserPassword: "user-password", LUKSPassphrase: "luks-passphrase"},
	}
}

func TestPlanIsWholeDiskOfflineLUKS(t *testing.T) {
	plan := Plan(testEnv(t, &fakeRunner{}), testChoices())
	var ids []string
	for _, s := range plan {
		ids = append(ids, s.ID)
	}
	want := "verify-embedded,partition,encrypt,format-mount,bootc-install,configure,tpm2,recovery-key,finish"
	if strings.Join(ids, ",") != want {
		t.Fatalf("got %s", strings.Join(ids, ","))
	}
	c := testChoices()
	c.LUKS, c.TPM2, c.RecoveryKey = false, false, false
	ids = ids[:0]
	for _, s := range Plan(testEnv(t, &fakeRunner{}), c) {
		ids = append(ids, s.ID)
	}
	if strings.Join(ids, ",") != "verify-embedded,partition,format-mount,bootc-install,configure,finish" {
		t.Fatalf("no-LUKS got %s", strings.Join(ids, ","))
	}
}

func TestInstallCommandsAndSecrets(t *testing.T) {
	r := &fakeRunner{}
	env := testEnv(t, r)
	recovery := ""
	env.RecoveryKey = &recovery
	for _, s := range Plan(env, testChoices()) {
		if err := s.Run(context.Background(), io.Discard); err != nil {
			t.Fatalf("%s: %v", s.ID, err)
		}
	}
	joined := strings.Join(r.calls, "\n")
	for _, want := range []string{
		"sgdisk --zap-all /dev/nvme0n1",
		"mkfs.vfat -F 32 -n ESP /dev/nvme0n1p1",
		"cryptsetup luksFormat --type luks2 --batch-mode /dev/nvme0n1p2",
		"mkfs.btrfs -f -L fristad /dev/mapper/fristad-root",
		"podman load -i " + filepath.Join(env.ImagesDir, "fristad-gaming_testing.oci"),
		"ghcr.io/huntedraven7/fristad-gaming:testing bootc install to-filesystem",
		"--skip-fetch-check",
		"rd.luks.name=11111111-2222-3333-4444-555555555555=fristad-root",
		"useradd --root " + env.TargetRoot + " -m -G wheel -s /bin/bash fristad",
		"systemd-cryptenroll",
		"--tpm2-device=auto",
		"umount -R " + env.TargetRoot,
		"cryptsetup close fristad-root",
	} {
		if !strings.Contains(joined, want) {
			t.Errorf("missing command %q in:\n%s", want, joined)
		}
	}
	for _, banned := range []string{"pacman", "bootc switch", "podman pull", "user-password", "luks-passphrase"} {
		if strings.Contains(joined, banned) {
			t.Errorf("command log contains banned %q", banned)
		}
	}
	// Secrets reached stdin only.
	stdins := strings.Join(r.stdins, "|")
	if !strings.Contains(stdins, "luks-passphrase") || !strings.Contains(stdins, "fristad:user-password") {
		t.Errorf("secrets not delivered via stdin: %q", stdins)
	}
	if !strings.HasPrefix(recovery, "ABCD1234-") {
		t.Errorf("recovery key not captured: %q", recovery)
	}
	// Configure wrote identity + handoff without secrets.
	hostname, _ := os.ReadFile(filepath.Join(env.TargetRoot, "etc", "hostname"))
	if string(hostname) != "fristad\n" {
		t.Errorf("hostname %q", hostname)
	}
	handoff, err := os.ReadFile(filepath.Join(env.TargetRoot, "var", "home", "fristad",
		".local", "state", "fristad", "setup", "choices.toml"))
	if err != nil || !strings.Contains(string(handoff), `variant = "fristad-gaming"`) {
		t.Errorf("handoff %v %s", err, handoff)
	}
	if strings.Contains(string(handoff), "password") {
		t.Error("handoff contains a secret")
	}
}

func TestVerifyEmbeddedRefusesMissingImage(t *testing.T) {
	env := testEnv(t, &fakeRunner{})
	env.Embedded = nil
	err := Plan(env, testChoices())[0].Run(context.Background(), io.Discard)
	if err == nil || !strings.Contains(err.Error(), "offline") {
		t.Fatalf("got %v", err)
	}
}

func writeFile(path, content string) error {
	return os.WriteFile(path, []byte(content), 0o600)
}

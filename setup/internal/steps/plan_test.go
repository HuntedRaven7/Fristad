package steps

import (
	"context"
	"errors"
	"io"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/HuntedRaven7/Fristad/setup/internal/choices"
)

func writeFile(path, content string) error { return os.WriteFile(path, []byte(content), 0o600) }

const sampleConf = "[options]\nHoldPkg = pacman\n\n[core]\nInclude = /etc/pacman.d/mirrorlist\n\n[extra]\nInclude = /etc/pacman.d/mirrorlist\n"

func TestInsertGemsRepo(t *testing.T) {
	out, changed, err := InsertGemsRepo(sampleConf, GemsBase+"stable")
	if err != nil || !changed {
		t.Fatalf("changed=%v err=%v", changed, err)
	}
	gems, core := strings.Index(out, "[gems]"), strings.Index(out, "[core]")
	if gems < 0 || gems > core {
		t.Fatalf("[gems] must precede [core]:\n%s", out)
	}
	if !strings.Contains(out, "SigLevel = Required DatabaseOptional\nServer = "+GemsBase+"stable") {
		t.Fatalf("missing signature policy or server:\n%s", out)
	}
	again, changed, err := InsertGemsRepo(out, GemsBase+"testing")
	if err != nil || changed || again != out {
		t.Fatalf("second insert must be a no-op (changed=%v err=%v)", changed, err)
	}
	if _, _, err := InsertGemsRepo("[options]\n", "x"); err == nil {
		t.Fatal("conf without [core] must error")
	}
}

func TestParseFingerprintsIgnoresSubkeys(t *testing.T) {
	out := "pub:-:255:22:AAAA:1::-:::scESC:::::ed25519:::0:\nfpr:::::::::" + GemsKeyFingerprint + ":\nsub:-:255:18:BBBB:1::::::e:::::cv25519::\nfpr:::::::::DEADBEEF:\n"
	got := ParseFingerprints(out)
	if len(got) != 1 || got[0] != GemsKeyFingerprint {
		t.Fatalf("got %v", got)
	}
}

type fakeRunner struct {
	calls  []string
	gpgOut string
	failOn string
}

func (f *fakeRunner) Run(_ context.Context, _ io.Writer, name string, args ...string) error {
	call := name + " " + strings.Join(args, " ")
	f.calls = append(f.calls, call)
	if f.failOn != "" && strings.Contains(call, f.failOn) {
		return errors.New("exit status 1")
	}
	return nil
}

func (f *fakeRunner) Output(_ context.Context, name string, args ...string) ([]byte, error) {
	f.calls = append(f.calls, name+" "+strings.Join(args, " "))
	return []byte(f.gpgOut), nil
}

type fakeFetcher struct{ err error }

func (f fakeFetcher) Fetch(context.Context, string) ([]byte, error) { return []byte("KEY"), f.err }

func testEnv(t *testing.T, r *fakeRunner) Env {
	dir := t.TempDir()
	conf := filepath.Join(dir, "pacman.conf")
	if err := writeFile(conf, sampleConf); err != nil {
		t.Fatal(err)
	}
	return Env{User: "ed", StateDir: filepath.Join(dir, "setup"), PacmanConf: conf,
		PacmanLock: filepath.Join(dir, "db.lck"), Runner: r, Fetcher: fakeFetcher{}, TempDir: dir}
}

func find(plan []Step, id string) Step {
	for _, s := range plan {
		if s.ID == id {
			return s
		}
	}
	return Step{}
}

func TestKeyWithWrongFingerprintIsRefused(t *testing.T) {
	r := &fakeRunner{gpgOut: "pub:-:255:22:AAAA:1::-:::scESC:::::ed25519:::0:\nfpr:::::::::0000000000000000000000000000000000000000:\n"}
	plan := Plan(testEnv(t, r), choices.Default())
	err := find(plan, "gems-key").Run(context.Background(), io.Discard)
	if err == nil || !strings.Contains(err.Error(), "refusing to trust") {
		t.Fatalf("got %v", err)
	}
	for _, c := range r.calls {
		if strings.Contains(c, "pacman-key") {
			t.Fatalf("untrusted key reached pacman-key: %s", c)
		}
	}
}

func TestKeyWithPinnedFingerprintIsTrusted(t *testing.T) {
	r := &fakeRunner{gpgOut: "pub:-:255:22:AAAA:1::-:::scESC:::::ed25519:::0:\nfpr:::::::::" + GemsKeyFingerprint + ":\n"}
	plan := Plan(testEnv(t, r), choices.Default())
	if err := find(plan, "gems-key").Run(context.Background(), io.Discard); err != nil {
		t.Fatal(err)
	}
	joined := strings.Join(r.calls, "\n")
	if !strings.Contains(joined, "pacman-key --lsign-key "+GemsKeyFingerprint) {
		t.Fatalf("key not locally signed:\n%s", joined)
	}
}

func TestPackagesRefuseAPacmanLockAndNeverPartialUpgrade(t *testing.T) {
	r := &fakeRunner{}
	env := testEnv(t, r)
	if err := writeFile(env.PacmanLock, ""); err != nil {
		t.Fatal(err)
	}
	step := find(Plan(env, choices.Default()), "packages")
	if err := step.Run(context.Background(), io.Discard); err == nil || !strings.Contains(err.Error(), "locked") {
		t.Fatalf("got %v", err)
	}
	if len(r.calls) != 0 {
		t.Fatalf("pacman ran despite the lock: %v", r.calls)
	}
	os.Remove(env.PacmanLock)
	if err := step.Run(context.Background(), io.Discard); err != nil {
		t.Fatal(err)
	}
	if got := r.calls[0]; !strings.Contains(got, "pacman -Syu --needed") || strings.Contains(got, " -Sy ") {
		t.Fatalf("got %s", got)
	}
}

func TestPlanFollowsChoices(t *testing.T) {
	c := choices.Default()
	ids := func() string {
		var out []string
		for _, s := range Plan(testEnv(t, &fakeRunner{}), c) {
			out = append(out, s.ID)
		}
		return strings.Join(out, ",")
	}
	if got := ids(); got != "gems-key,gems-repo,packages,apply-system,handoff" {
		t.Fatalf("got %s", got)
	}
	c.ArtCraft, c.AIAgents = true, []string{"claude"}
	if got := ids(); got != "gems-key,gems-repo,packages,apply-system,artcraft,ai-claude,handoff" {
		t.Fatalf("got %s", got)
	}
}

func TestApplySystemUsesTheInstallUser(t *testing.T) {
	r := &fakeRunner{}
	if err := find(Plan(testEnv(t, r), choices.Default()), "apply-system").Run(context.Background(), io.Discard); err != nil {
		t.Fatal(err)
	}
	if want := "sudo -n fristad apply system --install-user ed --first-install"; r.calls[0] != want {
		t.Fatalf("got %q", r.calls[0])
	}
}

func TestHandoffWritesChoicesAndVerifies(t *testing.T) {
	env := testEnv(t, &fakeRunner{})
	step := find(Plan(env, choices.Default()), "handoff")
	if step.Verify(context.Background()) {
		t.Fatal("verifies before running")
	}
	if err := step.Run(context.Background(), io.Discard); err != nil {
		t.Fatal(err)
	}
	if !step.Verify(context.Background()) {
		t.Fatal("does not verify after running")
	}
	b, _ := os.ReadFile(filepath.Join(env.StateDir, "choices.toml"))
	if !strings.Contains(string(b), `theme = "Tokyo Night"`) {
		t.Fatalf("got %s", b)
	}
}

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

func TestParseFingerprintsIgnoresSubkeys(t *testing.T) {
	out := "pub:-:255:22:AAAA:1::-:::scESC:::::ed25519:::0:\nfpr:::::::::" + SigningKeyFingerprint + ":\nsub:-:255:18:BBBB:1::::::e:::::cv25519::\nfpr:::::::::DEADBEEF:\n"
	got := ParseFingerprints(out)
	if len(got) != 1 || got[0] != SigningKeyFingerprint {
		t.Fatalf("got %v", got)
	}
}

type fakeRunner struct {
	calls     []string
	statusOut string
	statusErr error
}

func (f *fakeRunner) Run(_ context.Context, _ io.Writer, name string, args ...string) error {
	call := name + " " + strings.Join(args, " ")
	f.calls = append(f.calls, call)
	if call == "bootc status" {
		return f.statusErr
	}
	return nil
}

func (f *fakeRunner) Output(_ context.Context, name string, args ...string) ([]byte, error) {
	f.calls = append(f.calls, name+" "+strings.Join(args, " "))
	return []byte(f.statusOut), f.statusErr
}

type fakeFetcher struct{ err error }

func (f fakeFetcher) Fetch(context.Context, string) ([]byte, error) { return []byte("KEY"), f.err }

func testEnv(t *testing.T, r *fakeRunner) Env {
	dir := t.TempDir()
	return Env{User: "ed", StateDir: filepath.Join(dir, "setup"),
		Runner: r, Fetcher: fakeFetcher{}, TempDir: dir}
}

func find(plan []Step, id string) Step {
	for _, s := range plan {
		if s.ID == id {
			return s
		}
	}
	return Step{}
}

func TestPlanIsBootcOnly(t *testing.T) {
	c := choices.Default()
	ids := func() string {
		var out []string
		for _, s := range Plan(testEnv(t, &fakeRunner{}), c) {
			out = append(out, s.ID)
		}
		return strings.Join(out, ",")
	}
	if got := ids(); got != "bootc-switch,handoff" {
		t.Fatalf("got %s", got)
	}
	c.ArtCraft, c.AIAgents = true, []string{"claude"}
	if got := ids(); got != "bootc-switch,artcraft,ai-claude,handoff" {
		t.Fatalf("got %s", got)
	}
}

func TestBootcSwitchRefusesNonBootcSystem(t *testing.T) {
	r := &fakeRunner{statusErr: errors.New("not booted via bootc")}
	step := find(Plan(testEnv(t, r), choices.Default()), "bootc-switch")
	err := step.Run(context.Background(), io.Discard)
	if err == nil || !strings.Contains(err.Error(), "mutable Arch install track was removed") {
		t.Fatalf("got %v", err)
	}
	for _, call := range r.calls {
		if strings.Contains(call, "pacman") {
			t.Fatalf("mutable path reached pacman: %s", call)
		}
	}
}

func TestBootcSwitchUsesChosenImage(t *testing.T) {
	r := &fakeRunner{}
	c := choices.Default()
	c.Gaming, c.Channel = true, "testing"
	step := find(Plan(testEnv(t, r), c), "bootc-switch")
	if err := step.Run(context.Background(), io.Discard); err != nil {
		t.Fatal(err)
	}
	want := "sudo -n bootc switch ghcr.io/huntedraven7/fristad-gaming:testing"
	if r.calls[len(r.calls)-1] != want {
		t.Fatalf("got %v, want last %q", r.calls, want)
	}
	r.statusOut = "image: ghcr.io/huntedraven7/fristad-gaming:testing"
	if !step.Verify(context.Background()) {
		t.Fatal("does not verify on the chosen image")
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

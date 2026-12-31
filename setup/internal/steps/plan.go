package steps

import (
	"context"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"

	"github.com/HuntedRaven7/Fristad/setup/internal/choices"
	"github.com/HuntedRaven7/Fristad/setup/internal/sys"
)

// SigningKeyFingerprint is the Fristad signing key setup/bootstrap.sh
// verifies the setup binary against. It is no longer a pacman
// repository key: Fristad is bootc-only (ADR-0008) and there is no
// hosted [gems]/[fristad] repo to trust.
const SigningKeyFingerprint = "652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7"

// Env is what the install steps need from the machine. PacmanConf,
// PacmanLock, Fetcher, KeyURL and KeyFPR are retained only so callers
// compile unchanged; the bootc-only plan never touches pacman.
type Env struct {
	User       string
	StateDir   string // ~/.local/state/fristad/setup
	PacmanConf string
	PacmanLock string
	Runner     sys.Runner
	Fetcher    sys.Fetcher
	TempDir    string
	KeyURL     string
	KeyFPR     string
}

// ImageRef is the bootc image the choices select: gaming picks the
// gaming variant, channel picks the tag. NVIDIA/server variants are
// chosen by rebasing to that image directly (docs/bootc.md).
func ImageRef(c choices.Choices) string {
	image := "ghcr.io/huntedraven7/fristad"
	if c.Gaming {
		image += "-gaming"
	}
	return image + ":" + c.Channel
}

// Plan returns the ordered steps for the given choices. Bootc-only
// (ADR-0008): the TUI is a bootc installer/switcher. It never adds a
// pacman repository, never pacman-installs Fristad, and never applies
// a mutable system setup. On a system that is not already bootc it
// refuses with the install-media/rebase instructions instead of
// falling back to the removed mutable track.
func Plan(env Env, c choices.Choices) []Step {
	ref := ImageRef(c)
	plan := []Step{
		{
			ID:    "bootc-switch",
			Title: "Switch to the Fristad bootc image " + ref,
			Run: func(ctx context.Context, log io.Writer) error {
				if err := env.Runner.Run(ctx, io.Discard, "bootc", "status"); err != nil {
					return fmt.Errorf("this system is not a bootc system, and the mutable Arch install track was removed (ADR-0008): install Fristad from bootc install media, or rebase an existing bootc system with `bootc switch %s`, then rerun setup", ref)
				}
				return env.Runner.Run(ctx, log, "sudo", "-n", "bootc", "switch", ref)
			},
			Verify: func(ctx context.Context) bool {
				out, err := env.Runner.Output(ctx, "bootc", "status")
				return err == nil && strings.Contains(string(out), ref)
			},
		},
	}
	if c.ArtCraft {
		plan = append(plan, Step{
			ID: "artcraft", Title: "Install ArtCraft from FlatPark",
			Run: func(ctx context.Context, log io.Writer) error {
				return env.Runner.Run(ctx, log, "fristad-install-artcraft")
			},
			Verify: func(ctx context.Context) bool {
				return env.Runner.Run(ctx, io.Discard, "flatpak", "info", "ai.storyteller.artcraft-launcher") == nil
			},
		})
	}
	for _, agent := range c.AIAgents {
		plan = append(plan, Step{
			ID: "ai-" + agent, Title: "Install the " + agent + " CLI",
			Run: func(ctx context.Context, log io.Writer) error {
				return env.Runner.Run(ctx, log, "sudo", "-n", "fristad-install-ai-cli", agent)
			},
			Verify: func(ctx context.Context) bool {
				return env.Runner.Run(ctx, io.Discard, "fristad-install-ai-cli", "--check", agent) == nil
			},
		})
	}
	plan = append(plan, Step{
		ID: "handoff", Title: "Save choices for the first-login wizard",
		Run: func(context.Context, io.Writer) error {
			if err := os.MkdirAll(env.StateDir, 0o700); err != nil {
				return err
			}
			return os.WriteFile(filepath.Join(env.StateDir, "choices.toml"), []byte(c.Handoff()), 0o600)
		},
		// The wizard renames the file once it has applied it.
		Verify: func(context.Context) bool {
			for _, n := range []string{"choices.toml", "choices.toml.applied"} {
				if _, err := os.Stat(filepath.Join(env.StateDir, n)); err == nil {
					return true
				}
			}
			return false
		},
	})
	return plan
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

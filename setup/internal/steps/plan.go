package steps

import (
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"

	"github.com/HuntedRaven7/Fristad/setup/internal/choices"
	"github.com/HuntedRaven7/Fristad/setup/internal/sys"
)

const (
	// GemsKeyFingerprint is the Gems signing key shipped by fristad-keyring
	// (docs/fristad-channels.md).
	GemsKeyFingerprint = "652ACCB51DC2BF37158B7E350ECBDB17AEE9F8E7"
	GemsKeyURL         = "https://edward.tarxz.zip/gems/repo.gpg.asc"
	GemsBase           = "https://edward.tarxz.zip/gems/arch/"
)

// Packages are what the Gems repo must provide before `fristad apply system`
// can take over (README install steps).
var Packages = []string{"fristad-keyring", "fristad-settings", "fristad"}

// Env is what the install steps need from the machine.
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

// Plan returns the ordered steps for the given choices. Installation work is
// all existing fristad-* commands and package lists; the only logic here is
// the bootstrap that has to happen before those commands exist.
func Plan(env Env, c choices.Choices) []Step {
	if env.KeyURL == "" {
		env.KeyURL = GemsKeyURL
	}
	if env.KeyFPR == "" {
		env.KeyFPR = GemsKeyFingerprint
	}
	plan := []Step{
		{
			ID: "gems-key", Title: "Trust the Gems signing key",
			Run:    func(ctx context.Context, log io.Writer) error { return env.importKey(ctx, log) },
			Verify: func(ctx context.Context) bool { return env.keyTrusted(ctx) },
		},
		{
			ID: "gems-repo", Title: "Add the Gems " + c.Channel + " repository",
			Run:    func(ctx context.Context, log io.Writer) error { return env.addRepo(ctx, log, c.Channel) },
			Verify: func(context.Context) bool { return hasGemsSection(readString(env.PacmanConf)) },
		},
		{
			ID: "packages", Title: "Install Fristad packages",
			Run: func(ctx context.Context, log io.Writer) error { return env.installPackages(ctx, log) },
			Verify: func(ctx context.Context) bool {
				return env.Runner.Run(ctx, io.Discard, "pacman", append([]string{"-Q"}, Packages...)...) == nil
			},
		},
		{
			ID: "apply-system", Title: "Apply the Fristad system setup",
			Run: func(ctx context.Context, log io.Writer) error {
				return env.Runner.Run(ctx, log, "sudo", "-n", "fristad", "apply", "system",
					"--install-user", env.User, "--first-install")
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
// `gpg --show-keys --with-colons` output.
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

func (env Env) importKey(ctx context.Context, log io.Writer) error {
	key, err := env.Fetcher.Fetch(ctx, env.KeyURL)
	if err != nil {
		return fmt.Errorf("could not download the signing key (network down?): %w", err)
	}
	dir, err := os.MkdirTemp(env.TempDir, "fristad-setup-key-")
	if err != nil {
		return err
	}
	defer os.RemoveAll(dir)
	file := filepath.Join(dir, "gems.asc")
	if err := os.WriteFile(file, key, 0o600); err != nil {
		return err
	}
	out, err := env.Runner.Output(ctx, "gpg", "--show-keys", "--with-colons", "--fingerprint", file)
	if err != nil {
		return err
	}
	fprs := ParseFingerprints(string(out))
	if len(fprs) != 1 || fprs[0] != env.KeyFPR {
		return fmt.Errorf("the downloaded key has fingerprint %v, expected exactly %s; refusing to trust it", fprs, env.KeyFPR)
	}
	if err := env.Runner.Run(ctx, log, "sudo", "-n", "pacman-key", "--add", file); err != nil {
		return err
	}
	return env.Runner.Run(ctx, log, "sudo", "-n", "pacman-key", "--lsign-key", env.KeyFPR)
}

func (env Env) keyTrusted(ctx context.Context) bool {
	return env.Runner.Run(ctx, io.Discard, "sudo", "-n", "pacman-key", "--list-keys", env.KeyFPR) == nil
}

func (env Env) addRepo(ctx context.Context, log io.Writer, channel string) error {
	conf, err := os.ReadFile(env.PacmanConf)
	if err != nil {
		return err
	}
	updated, changed, err := InsertGemsRepo(string(conf), GemsBase+channel)
	if err != nil || !changed {
		return err
	}
	dir, err := os.MkdirTemp(env.TempDir, "fristad-setup-conf-")
	if err != nil {
		return err
	}
	defer os.RemoveAll(dir)
	file := filepath.Join(dir, "pacman.conf")
	if err := os.WriteFile(file, []byte(updated), 0o644); err != nil {
		return err
	}
	// Keep the original once; fristad apply system rewrites this file later.
	if err := env.Runner.Run(ctx, log, "sudo", "-n", "cp", "-n", env.PacmanConf, env.PacmanConf+".pre-fristad"); err != nil {
		return err
	}
	return env.Runner.Run(ctx, log, "sudo", "-n", "install", "-m", "644", file, env.PacmanConf)
}

func (env Env) installPackages(ctx context.Context, log io.Writer) error {
	if _, err := os.Stat(env.PacmanLock); err == nil {
		return fmt.Errorf("pacman is locked (%s). Another package manager may be running; if none is, remove the lock yourself and rerun", env.PacmanLock)
	} else if !errors.Is(err, os.ErrNotExist) {
		return err
	}
	// -Syu, never -Sy alone: refreshing databases without upgrading risks a
	// partial upgrade on a rolling distribution.
	args := append([]string{"-n", "pacman", "-Syu", "--needed", "--noconfirm"}, Packages...)
	return env.Runner.Run(ctx, log, "sudo", args...)
}

func readString(path string) string {
	b, _ := os.ReadFile(path)
	return string(b)
}

func hasGemsSection(conf string) bool {
	for _, l := range strings.Split(conf, "\n") {
		if strings.TrimSpace(l) == "[gems]" {
			return true
		}
	}
	return false
}

// InsertGemsRepo adds a [gems] section above [core]. A conf that already has
// one is returned unchanged: moving between channels is fristad-channel-set's
// job, not the bootstrap's.
func InsertGemsRepo(conf, server string) (string, bool, error) {
	if hasGemsSection(conf) {
		return conf, false, nil
	}
	lines := strings.Split(conf, "\n")
	for i, l := range lines {
		if strings.TrimSpace(l) == "[core]" {
			section := []string{"[gems]", "SigLevel = Required DatabaseOptional", "Server = " + server, ""}
			out := append(append(append([]string{}, lines[:i]...), section...), lines[i:]...)
			return strings.Join(out, "\n"), true, nil
		}
	}
	return "", false, errors.New("pacman.conf has no [core] section to put the Gems repository above")
}

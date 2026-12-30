// Command fristad-setup turns a documented archinstall base into Fristad. It
// is interactive only: pages for checks, choices, install and done, with
// progress kept in a state file so a rerun resumes.
package main

import (
	"context"
	"fmt"
	"os"
	"os/exec"
	"os/signal"
	"os/user"
	"path/filepath"
	"runtime"
	"time"

	"github.com/HuntedRaven7/Fristad/setup/internal/checks"
	"github.com/HuntedRaven7/Fristad/setup/internal/state"
	"github.com/HuntedRaven7/Fristad/setup/internal/steps"
	"github.com/HuntedRaven7/Fristad/setup/internal/sys"
	"github.com/HuntedRaven7/Fristad/setup/internal/ui"
)

var version = "dev"

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, "fristad-setup:", err)
		os.Exit(1)
	}
}

func isTerminal(f *os.File) bool {
	st, err := f.Stat()
	return err == nil && st.Mode()&os.ModeCharDevice != 0
}

func run() error {
	if len(os.Args) > 1 && os.Args[1] == "--version" {
		fmt.Println(version)
		return nil
	}
	if !isTerminal(os.Stdin) || !isTerminal(os.Stdout) {
		return fmt.Errorf("setup is interactive and needs a terminal")
	}
	u, err := user.Current()
	if err != nil {
		return err
	}
	if os.Geteuid() == 0 {
		return fmt.Errorf("run setup as your owner user, not root; it asks for sudo when needed")
	}
	stateDir := filepath.Join(u.HomeDir, ".local", "state", "fristad", "setup")
	if err := os.MkdirAll(stateDir, 0o700); err != nil {
		return err
	}
	st, err := state.Load(filepath.Join(stateDir, "state.json"))
	if err != nil {
		return err
	}
	logPath := filepath.Join(stateDir, "setup.log")
	logFile, err := os.OpenFile(logPath, os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o600)
	if err != nil {
		return err
	}
	defer logFile.Close()
	fmt.Fprintf(logFile, "\n=== setup %s started %s\n", version, time.Now().Format(time.RFC3339))

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt)
	defer stop()

	// Authenticate once, before the TUI owns the terminal; steps then use
	// `sudo -n`, kept warm by the refresher below.
	sudo := exec.Command("sudo", "-v")
	sudo.Stdin, sudo.Stdout, sudo.Stderr = os.Stdin, os.Stdout, os.Stderr
	if err := sudo.Run(); err != nil {
		return fmt.Errorf("sudo authentication failed: %w", err)
	}
	go keepSudoWarm(ctx)

	runner := sys.ExecRunner{}
	res, err := ui.Run(ui.Deps{
		Ctx: ctx,
		Checks: func(ctx context.Context) []checks.Result {
			return checks.Run(ctx, checks.Default(os.Geteuid(), runtime.GOARCH, runner))
		},
		State: st,
		StepsEnv: steps.Env{
			User: u.Username, StateDir: stateDir,
			PacmanConf: "/etc/pacman.conf", PacmanLock: "/var/lib/pacman/db.lck",
			Runner: runner, Fetcher: sys.HTTPFetcher{}, TempDir: os.TempDir(),
		},
		LogWriter: logFile,
		LogPath:   logPath,
		Version:   version,
	})
	if err != nil {
		return err
	}
	if res.Reboot {
		return exec.Command("sudo", "-n", "systemctl", "reboot").Run()
	}
	return res.Err
}

// keepSudoWarm renews the sudo timestamp so a long install never reaches a
// password prompt it cannot show. There is no change signal for sudo's
// timeout, so this one timer is the exception to "react, don't poll".
func keepSudoWarm(ctx context.Context) {
	t := time.NewTicker(2 * time.Minute)
	defer t.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-t.C:
			_ = exec.CommandContext(ctx, "sudo", "-n", "-v").Run()
		}
	}
}

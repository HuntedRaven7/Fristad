// Command fristad-installer is the Fristad live-ISO installer: a Go
// Bubble Tea TUI that installs an embedded bootc image to a whole disk,
// offline. Decisions (Edward, 2026-12-31): live ISO/USB, offline
// embedded image, whole disk only in v1, LUKS default on with optional
// TPM2/recovery key, variant/channel picker, and user/locale/timezone/
// keyboard collected in the TUI. It replaces the curl setup TUI and the
// bootc-switch-only interim; existing bootc systems rebase with
// `bootc switch` instead (docs/bootc.md).
package main

import (
	"context"
	"fmt"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"runtime"
	"time"

	"github.com/HuntedRaven7/Fristad/setup/internal/checks"
	"github.com/HuntedRaven7/Fristad/setup/internal/disks"
	"github.com/HuntedRaven7/Fristad/setup/internal/images"
	"github.com/HuntedRaven7/Fristad/setup/internal/state"
	"github.com/HuntedRaven7/Fristad/setup/internal/steps"
	"github.com/HuntedRaven7/Fristad/setup/internal/sys"
	"github.com/HuntedRaven7/Fristad/setup/internal/ui"
)

var version = "dev"

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, "fristad-installer:", err)
		os.Exit(1)
	}
}

func isTerminal(f *os.File) bool {
	st, err := f.Stat()
	return err == nil && st.Mode()&os.ModeCharDevice != 0
}

func imagesDir() string {
	if d := os.Getenv("FRISTAD_IMAGES_DIR"); d != "" {
		return d
	}
	return images.DefaultDir
}

func discoverDisks(ctx context.Context, runner sys.Runner) ([]disks.Disk, error) {
	out, err := runner.Output(ctx, "lsblk", "--json", "--bytes",
		"-o", "NAME,PATH,TYPE,SIZE,MODEL,RM,MOUNTPOINT")
	if err != nil {
		return nil, err
	}
	return disks.ParseCandidates(out)
}

func run() error {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt)
	defer stop()
	runner := sys.ExecRunner{}
	dir := imagesDir()

	if len(os.Args) > 1 {
		switch os.Args[1] {
		case "--version":
			fmt.Println(version)
			return nil
		case "--list-images":
			embedded, err := images.Load(dir)
			if err != nil {
				return err
			}
			for _, e := range embedded {
				fmt.Printf("%s %s %s\n", e.Ref(), e.File, e.SHA256)
			}
			return nil
		case "--list-disks":
			candidates, err := discoverDisks(ctx, runner)
			if err != nil {
				return err
			}
			for _, d := range candidates {
				fmt.Println(d.Label())
			}
			return nil
		default:
			return fmt.Errorf("unknown argument %q (installer is interactive; --list-images/--list-disks/--version only)", os.Args[1])
		}
	}
	if !isTerminal(os.Stdin) || !isTerminal(os.Stdout) {
		return fmt.Errorf("installer is interactive and needs a terminal")
	}
	if os.Geteuid() != 0 {
		return fmt.Errorf("run the installer as root from the Fristad live ISO; it partitions a whole disk")
	}
	embedded, err := images.Load(dir)
	if err != nil {
		// Checks page reports this as a failed embedded-image check.
		embedded = nil
	}
	candidates, err := discoverDisks(ctx, runner)
	if err != nil {
		candidates = nil
	}
	// Fresh state per live session: destructive steps must never be
	// skipped because an earlier attempt in this boot marked them done.
	stateDir, err := os.MkdirTemp("/run", "fristad-installer-*")
	if err != nil {
		stateDir, err = os.MkdirTemp("", "fristad-installer-*")
		if err != nil {
			return err
		}
	}
	st, err := state.Load(filepath.Join(stateDir, "state.json"))
	if err != nil {
		return err
	}
	logPath := "/var/log/fristad-installer.log"
	logFile, err := os.OpenFile(logPath, os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o600)
	if err != nil {
		logPath = filepath.Join(stateDir, "installer.log")
		logFile, err = os.OpenFile(logPath, os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o600)
		if err != nil {
			return err
		}
	}
	defer logFile.Close()
	fmt.Fprintf(logFile, "\n=== fristad-installer %s started %s (offline, embedded images in %s)\n",
		version, time.Now().Format(time.RFC3339), dir)

	res, err := ui.Run(ui.Deps{
		Ctx: ctx,
		Checks: func(context.Context) []checks.Result {
			return checks.Run(ctx, checks.Default(os.Geteuid(), runtime.GOARCH, dir, len(embedded), len(candidates)))
		},
		State: st,
		StepsEnv: steps.Env{
			Runner: runner, ImagesDir: dir, Embedded: embedded,
			TargetRoot: "/mnt/fristad",
		},
		Embedded:  embedded,
		Disks:     candidates,
		LogWriter: logFile,
		LogPath:   logPath,
		Version:   version,
	})
	if err != nil {
		return err
	}
	if res.Reboot {
		return exec.Command("systemctl", "reboot").Run()
	}
	return res.Err
}

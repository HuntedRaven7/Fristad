// Package sys is the one place the setup tool touches the machine: running
// commands and fetching URLs. Everything else takes these as interfaces so the
// step logic and the checks can be tested without a system.
package sys

import (
	"bytes"
	"context"
	"fmt"
	"io"
	"net/http"
	"os/exec"
	"strings"
	"time"
)

// Runner runs external commands.
type Runner interface {
	// Run streams the command's combined output to log.
	Run(ctx context.Context, log io.Writer, name string, args ...string) error
	// RunInput is Run with stdin. Secrets go through stdin only, never
	// argv (visible in ps) and never the log.
	RunInput(ctx context.Context, log io.Writer, stdin string, name string, args ...string) error
	// Output returns the command's stdout; a failure carries its stderr.
	Output(ctx context.Context, name string, args ...string) ([]byte, error)
	// OutputInput is Output with stdin, for commands whose stdout is
	// itself secret (systemd-cryptenroll --recovery-key).
	OutputInput(ctx context.Context, stdin string, name string, args ...string) ([]byte, error)
}

// ExecRunner runs real commands. Stdin is closed, so a command that wants to
// prompt fails instead of hanging behind the TUI.
type ExecRunner struct{}

func (ExecRunner) Run(ctx context.Context, log io.Writer, name string, args ...string) error {
	return ExecRunner{}.RunInput(ctx, log, "", name, args...)
}

func (ExecRunner) RunInput(ctx context.Context, log io.Writer, stdin string, name string, args ...string) error {
	fmt.Fprintf(log, "$ %s %v\n", name, args)
	cmd := exec.CommandContext(ctx, name, args...)
	if stdin != "" {
		cmd.Stdin = strings.NewReader(stdin)
	}
	cmd.Stdout = log
	cmd.Stderr = log
	return cmd.Run()
}

func (ExecRunner) Output(ctx context.Context, name string, args ...string) ([]byte, error) {
	return ExecRunner{}.OutputInput(ctx, "", name, args...)
}

func (ExecRunner) OutputInput(ctx context.Context, stdin string, name string, args ...string) ([]byte, error) {
	var stderr bytes.Buffer
	cmd := exec.CommandContext(ctx, name, args...)
	if stdin != "" {
		cmd.Stdin = strings.NewReader(stdin)
	}
	cmd.Stderr = &stderr
	out, err := cmd.Output()
	if err != nil {
		return out, fmt.Errorf("%s: %w: %s", name, err, bytes.TrimSpace(stderr.Bytes()))
	}
	return out, nil
}

// Fetcher downloads a URL into memory.
type Fetcher interface {
	Fetch(ctx context.Context, url string) ([]byte, error)
}

// HTTPFetcher fetches over HTTPS with a bounded body size.
type HTTPFetcher struct{ Client *http.Client }

const maxBody = 1 << 20

func (f HTTPFetcher) Fetch(ctx context.Context, url string) ([]byte, error) {
	client := f.Client
	if client == nil {
		client = &http.Client{Timeout: 60 * time.Second}
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, url, nil)
	if err != nil {
		return nil, err
	}
	resp, err := client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("GET %s: %s", url, resp.Status)
	}
	return io.ReadAll(io.LimitReader(resp.Body, maxBody))
}

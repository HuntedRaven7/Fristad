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
	"time"
)

// Runner runs external commands.
type Runner interface {
	// Run streams the command's combined output to log.
	Run(ctx context.Context, log io.Writer, name string, args ...string) error
	// Output returns the command's stdout; a failure carries its stderr.
	Output(ctx context.Context, name string, args ...string) ([]byte, error)
}

// ExecRunner runs real commands. Stdin is closed, so a command that wants to
// prompt fails instead of hanging behind the TUI.
type ExecRunner struct{}

func (ExecRunner) Run(ctx context.Context, log io.Writer, name string, args ...string) error {
	fmt.Fprintf(log, "$ %s %v\n", name, args)
	cmd := exec.CommandContext(ctx, name, args...)
	cmd.Stdout = log
	cmd.Stderr = log
	return cmd.Run()
}

func (ExecRunner) Output(ctx context.Context, name string, args ...string) ([]byte, error) {
	var stderr bytes.Buffer
	cmd := exec.CommandContext(ctx, name, args...)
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

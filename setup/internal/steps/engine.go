// Package steps is the install state machine. A step is a named, idempotent
// action; the engine runs them in order, records each finished one in the
// state file, and on a rerun skips every step whose result still verifies.
// The UI only watches the events the engine emits, so the same engine is
// driven directly by tests.
package steps

import (
	"context"
	"fmt"
	"io"
	"time"

	"github.com/HuntedRaven7/Fristad/setup/internal/state"
)

// Step is one unit of installation.
type Step struct {
	ID    string
	Title string
	// Run does the work. It must be safe to run again after a partial run.
	Run func(ctx context.Context, log io.Writer) error
	// Verify reports whether the step's result is still in place. A nil Verify
	// trusts the state file.
	Verify func(ctx context.Context) bool
}

// EventKind classifies engine progress.
type EventKind int

const (
	Started EventKind = iota
	Skipped
	Finished
	Failed
	AllDone
)

// Event is one progress report.
type Event struct {
	Kind  EventKind
	Index int // position in the plan
	Step  Step
	Err   error
}

// Error is a failed step, worded for the person at the terminal: what
// happened, whether a rerun is safe, and where the log is.
type Error struct {
	Step    Step
	Err     error
	LogPath string
}

func (e *Error) Error() string {
	return fmt.Sprintf("%s failed: %v\nNothing was rolled back and rerunning the setup is safe: it resumes at this step.\nLog: %s",
		e.Step.Title, e.Err, e.LogPath)
}

func (e *Error) Unwrap() error { return e.Err }

// Engine runs a plan against a state file.
type Engine struct {
	State   *state.State
	LogPath string
	Now     func() time.Time
}

// Run executes the plan, sending events on ch (which may be nil). It stops at
// the first failure and returns an *Error; cancelling ctx stops it between or
// during steps and returns ctx's error.
func (e *Engine) Run(ctx context.Context, plan []Step, log io.Writer, ch chan<- Event) error {
	emit := func(ev Event) {
		if ch != nil {
			ch <- ev
		}
	}
	now := e.Now
	if now == nil {
		now = time.Now
	}
	for i, s := range plan {
		if err := ctx.Err(); err != nil {
			return err
		}
		if e.State.IsDone(s.ID) {
			if s.Verify == nil || s.Verify(ctx) {
				emit(Event{Kind: Skipped, Index: i, Step: s})
				continue
			}
			fmt.Fprintf(log, "step %s was done earlier but no longer verifies; running it again\n", s.ID)
			if err := e.State.Forget(s.ID); err != nil {
				return e.fail(emit, i, s, err)
			}
		} else if s.Verify != nil && s.Verify(ctx) {
			// Done by hand or by an earlier version: adopt instead of redoing.
			if err := e.State.MarkDone(s.ID, now()); err != nil {
				return e.fail(emit, i, s, err)
			}
			emit(Event{Kind: Skipped, Index: i, Step: s})
			continue
		}
		emit(Event{Kind: Started, Index: i, Step: s})
		fmt.Fprintf(log, "== %s\n", s.Title)
		if err := s.Run(ctx, log); err != nil {
			if cerr := ctx.Err(); cerr != nil {
				return cerr
			}
			return e.fail(emit, i, s, err)
		}
		if err := e.State.MarkDone(s.ID, now()); err != nil {
			return e.fail(emit, i, s, fmt.Errorf("could not save progress: %w", err))
		}
		emit(Event{Kind: Finished, Index: i, Step: s})
	}
	emit(Event{Kind: AllDone, Index: len(plan)})
	return nil
}

func (e *Engine) fail(emit func(Event), i int, s Step, err error) error {
	werr := &Error{Step: s, Err: err, LogPath: e.LogPath}
	emit(Event{Kind: Failed, Index: i, Step: s, Err: werr})
	return werr
}

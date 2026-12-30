package steps

import (
	"bytes"
	"context"
	"errors"
	"io"
	"path/filepath"
	"strings"
	"testing"

	"github.com/HuntedRaven7/Fristad/setup/internal/state"
)

type recorder struct{ ran []string }

func (r *recorder) step(id string, err error, verify func(context.Context) bool) Step {
	return Step{ID: id, Title: id, Verify: verify, Run: func(context.Context, io.Writer) error {
		r.ran = append(r.ran, id)
		return err
	}}
}

func newEngine(t *testing.T) (*Engine, string) {
	t.Helper()
	path := filepath.Join(t.TempDir(), "state.json")
	st, err := state.Load(path)
	if err != nil {
		t.Fatal(err)
	}
	return &Engine{State: st, LogPath: "/tmp/setup.log"}, path
}

func TestFailureStopsAndRerunResumes(t *testing.T) {
	e, path := newEngine(t)
	rec := &recorder{}
	boom := errors.New("network down")
	plan := []Step{rec.step("a", nil, nil), rec.step("b", boom, nil), rec.step("c", nil, nil)}

	err := e.Run(context.Background(), plan, io.Discard, nil)
	var serr *Error
	if !errors.As(err, &serr) || serr.Step.ID != "b" || !errors.Is(err, boom) {
		t.Fatalf("want *Error for b wrapping boom, got %v", err)
	}
	for _, want := range []string{"network down", "rerunning the setup is safe", "/tmp/setup.log"} {
		if !strings.Contains(err.Error(), want) {
			t.Errorf("error lacks %q: %s", want, err)
		}
	}
	if strings.Join(rec.ran, "") != "ab" {
		t.Fatalf("ran %v", rec.ran)
	}

	// New process: state comes back from disk, b now works.
	st, err := state.Load(path)
	if err != nil {
		t.Fatal(err)
	}
	e2 := &Engine{State: st}
	rec2 := &recorder{}
	plan = []Step{rec2.step("a", nil, nil), rec2.step("b", nil, nil), rec2.step("c", nil, nil)}
	if err := e2.Run(context.Background(), plan, io.Discard, nil); err != nil {
		t.Fatal(err)
	}
	if strings.Join(rec2.ran, "") != "bc" {
		t.Fatalf("resume ran %v, want b c", rec2.ran)
	}
}

func TestFinishedSystemIsANoOp(t *testing.T) {
	e, _ := newEngine(t)
	rec := &recorder{}
	ok := func(context.Context) bool { return true }
	plan := []Step{rec.step("a", nil, ok), rec.step("b", nil, nil)}
	if err := e.Run(context.Background(), plan, io.Discard, nil); err != nil {
		t.Fatal(err)
	}
	rec.ran = nil
	if err := e.Run(context.Background(), plan, io.Discard, nil); err != nil {
		t.Fatal(err)
	}
	if len(rec.ran) != 0 {
		t.Fatalf("second run executed %v", rec.ran)
	}
}

func TestStaleStepIsRepaired(t *testing.T) {
	e, _ := newEngine(t)
	rec := &recorder{}
	good := true
	plan := []Step{rec.step("a", nil, func(context.Context) bool { return good })}
	if err := e.Run(context.Background(), plan, io.Discard, nil); err != nil {
		t.Fatal(err)
	}
	// First run: Verify was true before Run, so it was adopted, not run.
	if len(rec.ran) != 0 || !e.State.IsDone("a") {
		t.Fatalf("pre-existing result should be adopted; ran=%v", rec.ran)
	}
	good = false
	var log bytes.Buffer
	if err := e.Run(context.Background(), plan, &log, nil); err != nil {
		t.Fatal(err)
	}
	if len(rec.ran) != 1 || !strings.Contains(log.String(), "no longer verifies") {
		t.Fatalf("stale step not rerun: ran=%v log=%s", rec.ran, log.String())
	}
}

func TestEventsAndCancel(t *testing.T) {
	e, _ := newEngine(t)
	rec := &recorder{}
	ch := make(chan Event, 16)
	plan := []Step{rec.step("a", nil, nil)}
	if err := e.Run(context.Background(), plan, io.Discard, ch); err != nil {
		t.Fatal(err)
	}
	close(ch)
	var kinds []EventKind
	for ev := range ch {
		kinds = append(kinds, ev.Kind)
	}
	if len(kinds) != 3 || kinds[0] != Started || kinds[1] != Finished || kinds[2] != AllDone {
		t.Fatalf("events %v", kinds)
	}

	ctx, cancel := context.WithCancel(context.Background())
	cancel()
	e2, _ := newEngine(t)
	if err := e2.Run(ctx, plan, io.Discard, nil); !errors.Is(err, context.Canceled) {
		t.Fatalf("got %v", err)
	}
}

func TestDamagedStateIsNotReset(t *testing.T) {
	path := filepath.Join(t.TempDir(), "state.json")
	if err := writeFile(path, "{not json"); err != nil {
		t.Fatal(err)
	}
	if _, err := state.Load(path); err == nil || !strings.Contains(err.Error(), "damaged") {
		t.Fatalf("got %v", err)
	}
}

// Package state persists which setup steps finished, so a rerun resumes.
package state

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"time"

	"github.com/HuntedRaven7/Fristad/setup/internal/choices"
)

const version = 1

// State is the on-disk record of a setup run.
type State struct {
	Version int                  `json:"version"`
	Choices *choices.Choices     `json:"choices,omitempty"`
	Done    map[string]time.Time `json:"done"`

	path string
}

// Load reads the state file. A missing file is a fresh state; a file that
// cannot be parsed is an error, so a damaged record is never silently reset.
func Load(path string) (*State, error) {
	s := &State{Version: version, Done: map[string]time.Time{}, path: path}
	data, err := os.ReadFile(path)
	if errors.Is(err, os.ErrNotExist) {
		return s, nil
	}
	if err != nil {
		return nil, err
	}
	if err := json.Unmarshal(data, s); err != nil {
		return nil, fmt.Errorf("state file %s is damaged (%w); move it aside to start over", path, err)
	}
	if s.Version != version {
		return nil, fmt.Errorf("state file %s has version %d, this setup understands %d", path, s.Version, version)
	}
	if s.Done == nil {
		s.Done = map[string]time.Time{}
	}
	s.path = path
	return s, nil
}

// IsDone reports whether the step finished in an earlier run.
func (s *State) IsDone(id string) bool {
	_, ok := s.Done[id]
	return ok
}

// MarkDone records a finished step and saves.
func (s *State) MarkDone(id string, at time.Time) error {
	s.Done[id] = at
	return s.Save()
}

// Forget drops a step whose result no longer verifies, and saves.
func (s *State) Forget(id string) error {
	delete(s.Done, id)
	return s.Save()
}

// Save writes the file atomically with owner-only permissions.
func (s *State) Save() error {
	if err := os.MkdirAll(filepath.Dir(s.path), 0o700); err != nil {
		return err
	}
	data, err := json.MarshalIndent(s, "", "  ")
	if err != nil {
		return err
	}
	tmp := s.path + ".tmp"
	if err := os.WriteFile(tmp, data, 0o600); err != nil {
		return err
	}
	return os.Rename(tmp, s.path)
}

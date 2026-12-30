package ui

import (
	tea "github.com/charmbracelet/bubbletea"
	"testing"

	"github.com/HuntedRaven7/Fristad/setup/internal/choices"
)

func TestFormRoundTripsDefaults(t *testing.T) {
	d := choices.Default()
	got := newForm(d).choices()
	if err := got.Validate(); err != nil {
		t.Fatal(err)
	}
	if got.Theme != d.Theme || got.Editor != d.Editor || got.Channel != d.Channel ||
		!got.DevTools || got.Gaming || len(got.Flatpaks) != len(d.Flatpaks) {
		t.Fatalf("got %+v", got)
	}
}

func TestFormEdits(t *testing.T) {
	f := newForm(choices.Default())
	f.cursor = 2 // channel
	f.cycle(1)
	f.cursor = 3 // first Flatpak off
	f.toggle()
	for f.rows[f.cursor].group != "gaming" {
		f.move(1)
	}
	f.toggle()
	for f.rows[f.cursor].group != "agent" {
		f.move(1)
	}
	f.toggle()
	c := f.choices()
	if c.Channel != "testing" || !c.Gaming || len(c.Flatpaks) != 2 || len(c.AIAgents) != 1 {
		t.Fatalf("got %+v", c)
	}
	if err := c.Validate(); err != nil {
		t.Fatal(err)
	}
	f.cursor = 0
	f.move(-1)
	if f.cursor != len(f.rows)-1 {
		t.Fatal("cursor does not wrap")
	}
}

func TestLineSinkSplitsAndNeverBlocks(t *testing.T) {
	ch := make(chan tea.Msg, 2)
	s := &lineSink{out: ch}
	s.Write([]byte("one\ntw"))
	s.Write([]byte("o\nthree\nfour\n")) // channel holds two; the rest are dropped, not blocked on
	if a, b := <-ch, <-ch; a != lineMsg("one") || b != lineMsg("two") {
		t.Fatalf("got %v %v", a, b)
	}
}

package ui

import (
	"slices"

	"github.com/HuntedRaven7/Fristad/setup/internal/choices"
)

type rowKind int

const (
	rowSingle rowKind = iota // cycle through options with left/right
	rowToggle                // flip with space
)

type row struct {
	kind    rowKind
	label   string
	options []choices.Option // rowSingle
	index   int              // rowSingle: selected option
	value   string           // rowToggle: the Flatpak/agent ID, when it has one
	on      bool             // rowToggle
	group   string           // which Choices field a toggle feeds
}

// form is the choices page. It is plain data so tests drive it without a TTY.
type form struct {
	rows   []row
	cursor int
}

func single(label string, values []string, label2 func(string) string, current string) row {
	r := row{kind: rowSingle, label: label}
	for i, v := range values {
		r.options = append(r.options, choices.Option{Value: v, Label: label2(v)})
		if v == current {
			r.index = i
		}
	}
	return r
}

func ident(s string) string { return s }

func newForm(c choices.Choices) *form {
	f := &form{}
	f.rows = append(f.rows,
		single("Theme", choices.Themes, choices.ThemeName, c.Theme),
		single("Editor", choices.Editors, ident, c.Editor),
		single("Channel", choices.Channels, ident, c.Channel),
	)
	for _, o := range choices.Flatpaks {
		f.rows = append(f.rows, row{kind: rowToggle, label: o.Label, value: o.Value, group: "flatpak", on: slices.Contains(c.Flatpaks, o.Value)})
	}
	f.rows = append(f.rows,
		row{kind: rowToggle, label: "Development tools (mise, git, Docker)", group: "dev", on: c.DevTools},
		row{kind: rowToggle, label: "Gaming recipe (Steam, gamemode, MangoHud)", group: "gaming", on: c.Gaming},
		row{kind: rowToggle, label: "ArtCraft (from FlatPark)", group: "artcraft", on: c.ArtCraft},
	)
	for _, o := range choices.AIAgents {
		f.rows = append(f.rows, row{kind: rowToggle, label: o.Label + " CLI", value: o.Value, group: "agent", on: slices.Contains(c.AIAgents, o.Value)})
	}
	return f
}

func (f *form) move(d int) {
	f.cursor = (f.cursor + d + len(f.rows)) % len(f.rows)
}

// cycle moves a single-choice row, wrapping.
func (f *form) cycle(d int) {
	r := &f.rows[f.cursor]
	if r.kind == rowSingle {
		r.index = (r.index + d + len(r.options)) % len(r.options)
	}
}

func (f *form) toggle() {
	if r := &f.rows[f.cursor]; r.kind == rowToggle {
		r.on = !r.on
	}
}

func (f *form) choices() choices.Choices {
	var c choices.Choices
	c.Flatpaks = []string{}
	for _, r := range f.rows {
		switch {
		case r.kind == rowSingle && r.label == "Theme":
			c.Theme = r.options[r.index].Value
		case r.kind == rowSingle && r.label == "Editor":
			c.Editor = r.options[r.index].Value
		case r.kind == rowSingle && r.label == "Channel":
			c.Channel = r.options[r.index].Value
		case r.kind == rowToggle && r.on:
			switch r.group {
			case "flatpak":
				c.Flatpaks = append(c.Flatpaks, r.value)
			case "agent":
				c.AIAgents = append(c.AIAgents, r.value)
			case "dev":
				c.DevTools = true
			case "gaming":
				c.Gaming = true
			case "artcraft":
				c.ArtCraft = true
			}
		}
	}
	return c
}

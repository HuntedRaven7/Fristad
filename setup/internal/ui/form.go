package ui

import (
	"slices"
	"strings"

	"github.com/HuntedRaven7/Fristad/setup/internal/choices"
	"github.com/HuntedRaven7/Fristad/setup/internal/disks"
	"github.com/HuntedRaven7/Fristad/setup/internal/images"
	"github.com/HuntedRaven7/Fristad/setup/internal/steps"
)

type rowKind int

const (
	rowSingle   rowKind = iota // cycle with left/right
	rowToggle                  // flip with space
	rowText                    // type to edit
	rowPassword                // type to edit, masked, never persisted
)

type row struct {
	kind    rowKind
	label   string
	options []choices.Option
	index   int
	value   string // toggle ID, or text/password content
	on      bool
	group   string
}

// form is the choices page. Plain data so tests drive it without a TTY.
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

func singleOpts(label string, opts []choices.Option, current string) row {
	r := row{kind: rowSingle, label: label, options: opts}
	for i, o := range opts {
		if o.Value == current {
			r.index = i
		}
	}
	return r
}

func ident(s string) string { return s }

// newForm builds the installer form. Variant/channel/disk options come
// from what the ISO embeds and what disks exist — offline means the
// picker cannot offer what is not here.
func newForm(c choices.Choices, embedded []images.Embedded, candidates []disks.Disk) *form {
	f := &form{}
	var variantOpts []choices.Option
	seen := map[string]bool{}
	for _, e := range embedded {
		if seen[e.Variant] {
			continue
		}
		seen[e.Variant] = true
		label := e.Variant
		for _, v := range choices.Variants {
			if v.Value == e.Variant {
				label = v.Label
			}
		}
		variantOpts = append(variantOpts, choices.Option{Value: e.Variant, Label: label})
	}
	if len(variantOpts) == 0 {
		variantOpts = choices.Variants
	}
	var channelOpts []choices.Option
	seen = map[string]bool{}
	for _, e := range embedded {
		if !seen[e.Channel] {
			seen[e.Channel] = true
			channelOpts = append(channelOpts, choices.Option{Value: e.Channel, Label: e.Channel})
		}
	}
	if len(channelOpts) == 0 {
		for _, ch := range choices.Channels {
			channelOpts = append(channelOpts, choices.Option{Value: ch, Label: ch})
		}
	}
	var diskOpts []choices.Option
	for _, d := range candidates {
		diskOpts = append(diskOpts, choices.Option{Value: d.Path, Label: d.Label()})
	}
	if c.Disk == "" && len(candidates) > 0 {
		c.Disk = candidates[0].Path
	}
	// Default variant/channel to something embedded when possible.
	if _, ok := images.Find(embedded, c.Variant, c.Channel); !ok && len(embedded) > 0 {
		c.Variant, c.Channel = embedded[0].Variant, embedded[0].Channel
	}
	f.rows = append(f.rows,
		singleOpts("Variant", variantOpts, c.Variant),
		singleOpts("Channel", channelOpts, c.Channel),
		singleOpts("Disk (ERASED)", diskOpts, c.Disk),
		row{kind: rowToggle, label: "LUKS encryption (recommended)", group: "luks", on: c.LUKS},
		row{kind: rowToggle, label: "TPM2 auto-unlock", group: "tpm2", on: c.TPM2},
		row{kind: rowToggle, label: "Generate recovery key", group: "recovery", on: c.RecoveryKey},
		row{kind: rowText, label: "Hostname", group: "hostname", value: c.Hostname},
		row{kind: rowText, label: "Username", group: "username", value: c.Username},
		row{kind: rowPassword, label: "User password", group: "userpass"},
		row{kind: rowPassword, label: "User password (again)", group: "userpass2"},
		row{kind: rowPassword, label: "LUKS passphrase", group: "lukspass"},
		row{kind: rowPassword, label: "LUKS passphrase (again)", group: "lukspass2"},
		single("Locale", choices.Locales, ident, c.Locale),
		single("Timezone", choices.Timezones, ident, c.Timezone),
		single("Keyboard", choices.Keymaps, ident, c.Keymap),
		single("Theme", choices.Themes, choices.ThemeName, c.Theme),
		single("Editor", choices.Editors, ident, c.Editor),
	)
	for _, o := range choices.Flatpaks {
		f.rows = append(f.rows, row{kind: rowToggle, label: o.Label, value: o.Value, group: "flatpak", on: slices.Contains(c.Flatpaks, o.Value)})
	}
	f.rows = append(f.rows,
		row{kind: rowToggle, label: "Development tools (mise, git, Docker)", group: "dev", on: c.DevTools},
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

func (f *form) cycle(d int) {
	r := &f.rows[f.cursor]
	if r.kind == rowSingle && len(r.options) > 0 {
		r.index = (r.index + d + len(r.options)) % len(r.options)
	}
}

func (f *form) toggle() {
	if r := &f.rows[f.cursor]; r.kind == rowToggle {
		r.on = !r.on
	}
}

// typeRune edits a text/password row; returns false for other rows so
// the UI can treat the key as a command instead.
func (f *form) typeRune(s string) bool {
	r := &f.rows[f.cursor]
	if r.kind != rowText && r.kind != rowPassword {
		return false
	}
	if s == "backspace" {
		if len(r.value) > 0 {
			r.value = r.value[:len(r.value)-1]
		}
		return true
	}
	if len(s) == 1 && s >= " " && s != " " || (r.kind == rowPassword && s == " ") {
		r.value += s
		return true
	}
	return false
}

func (f *form) choices() choices.Choices {
	c := choices.Default()
	c.Flatpaks = []string{}
	c.LUKS, c.TPM2, c.RecoveryKey, c.DevTools, c.ArtCraft = false, false, false, false, false
	for _, r := range f.rows {
		switch {
		case r.kind == rowSingle && len(r.options) > 0:
			v := r.options[r.index].Value
			switch r.label {
			case "Variant":
				c.Variant = v
				c.Gaming = strings.Contains(v, "gaming")
			case "Channel":
				c.Channel = v
			case "Disk (ERASED)":
				c.Disk = v
			case "Locale":
				c.Locale = v
			case "Timezone":
				c.Timezone = v
			case "Keyboard":
				c.Keymap = v
			case "Theme":
				c.Theme = v
			case "Editor":
				c.Editor = v
			}
		case r.kind == rowText:
			switch r.group {
			case "hostname":
				c.Hostname = r.value
			case "username":
				c.Username = r.value
			}
		case r.kind == rowToggle && r.on:
			switch r.group {
			case "luks":
				c.LUKS = true
			case "tpm2":
				c.TPM2 = true
			case "recovery":
				c.RecoveryKey = true
			case "flatpak":
				c.Flatpaks = append(c.Flatpaks, r.value)
			case "agent":
				c.AIAgents = append(c.AIAgents, r.value)
			case "dev":
				c.DevTools = true
			case "artcraft":
				c.ArtCraft = true
			}
		}
	}
	return c
}

// secrets extracts and cross-checks the password rows.
func (f *form) secrets(c choices.Choices) (steps.Secrets, error) {
	vals := map[string]string{}
	for _, r := range f.rows {
		if r.kind == rowPassword {
			vals[r.group] = r.value
		}
	}
	if vals["userpass"] != vals["userpass2"] {
		return steps.Secrets{}, errString("user passwords do not match")
	}
	if c.LUKS && vals["lukspass"] != vals["lukspass2"] {
		return steps.Secrets{}, errString("LUKS passphrases do not match")
	}
	s := steps.Secrets{UserPassword: vals["userpass"], LUKSPassphrase: vals["lukspass"]}
	return s, s.Validate(c)
}

type errString string

func (e errString) Error() string { return string(e) }

// Package choices holds what the user picks on the choices page, and hands it
// to the first-login wizard (bin/fristad-first-boot-wizard), which applies
// theme, editor, channel, Flatpaks and the rest through the existing
// fristad-* commands once a desktop session exists.
package choices

import (
	"fmt"
	"slices"
	"strings"
)

// Themes are the bundled theme folders under themes/. A test keeps the list in
// step with the directory; the wizard falls back to the default for any name it
// does not know.
var Themes = []string{
	"anduril-bluechip", "catppuccin", "catppuccin-latte", "ethereal", "everforest",
	"flexoki-light", "gruvbox", "hackerman", "jade-horse", "kanagawa", "last-horizon",
	"lumon", "lupine", "matte-black", "miasma", "nord", "retro-82", "ristretto",
	"rose-pine", "solitude", "starship", "tokyo-night", "vantablack", "white",
}

// Editors and Channels mirror the wizard's EDITOR_CHOICES and CHANNEL_CHOICES.
var (
	Editors  = []string{"nvim", "code", "zed", "helix", "vim", "emacs", "cursor", "sublime_text"}
	Channels = []string{"stable", "testing"}
)

// Flatpaks are the wizard's allowlisted apps, with labels for the UI.
var Flatpaks = []Option{
	{"com.google.Chrome", "Google Chrome (default browser)"},
	{"be.alexandervanhee.gradia", "Gradia (screenshots)"},
	{"com.discordapp.Discord", "Discord (chat)"},
}

// AIAgents are coding-agent CLIs offered during setup, as accepted by
// fristad-install-ai-cli.
var AIAgents = []Option{
	{"claude", "Claude Code"},
	{"codex", "OpenAI Codex"},
	{"opencode", "opencode"},
}

// Option is a pickable value with a display label.
type Option struct{ Value, Label string }

// Choices is the full set of answers.
type Choices struct {
	Theme    string   `json:"theme"`
	Editor   string   `json:"editor"`
	Channel  string   `json:"channel"`
	Flatpaks []string `json:"flatpaks"`
	DevTools bool     `json:"dev_tools"`
	Gaming   bool     `json:"gaming"`
	ArtCraft bool     `json:"artcraft"`
	AIAgents []string `json:"ai_agents"`
}

// Default mirrors the wizard's defaults: Tokyo Night, Neovim, stable, every
// Flatpak, dev tools on, gaming off.
func Default() Choices {
	apps := make([]string, 0, len(Flatpaks))
	for _, f := range Flatpaks {
		apps = append(apps, f.Value)
	}
	return Choices{
		Theme:    "tokyo-night",
		Editor:   "nvim",
		Channel:  "stable",
		Flatpaks: apps,
		DevTools: true,
	}
}

// ThemeName turns a theme folder into the name fristad-theme-set takes
// (tokyo-night -> Tokyo Night), the same transform as fristad-theme-list.
func ThemeName(folder string) string {
	words := strings.Split(folder, "-")
	for i, w := range words {
		if w != "" {
			words[i] = strings.ToUpper(w[:1]) + w[1:]
		}
	}
	return strings.Join(words, " ")
}

// Validate rejects values the wizard and install steps would not accept.
func (c Choices) Validate() error {
	if !slices.Contains(Themes, c.Theme) {
		return fmt.Errorf("unknown theme %q", c.Theme)
	}
	if !slices.Contains(Editors, c.Editor) {
		return fmt.Errorf("unknown editor %q", c.Editor)
	}
	if !slices.Contains(Channels, c.Channel) {
		return fmt.Errorf("unknown channel %q", c.Channel)
	}
	for _, f := range c.Flatpaks {
		if !hasValue(Flatpaks, f) {
			return fmt.Errorf("unknown Flatpak %q", f)
		}
	}
	for _, a := range c.AIAgents {
		if !hasValue(AIAgents, a) {
			return fmt.Errorf("unknown AI agent %q", a)
		}
	}
	return nil
}

func hasValue(opts []Option, v string) bool {
	return slices.ContainsFunc(opts, func(o Option) bool { return o.Value == v })
}

// Handoff renders the file the first-login wizard reads: the subset of
// choices it applies, in its state-file TOML dialect (Flatpaks space-separated).
func (c Choices) Handoff() string {
	browser := "keep"
	if slices.Contains(c.Flatpaks, "com.google.Chrome") {
		browser = "chrome"
	}
	var b strings.Builder
	b.WriteString("version = 1\n")
	fmt.Fprintf(&b, "theme = %q\n", ThemeName(c.Theme))
	fmt.Fprintf(&b, "flatpaks = %q\n", strings.Join(c.Flatpaks, " "))
	fmt.Fprintf(&b, "dev_tools = %t\n", c.DevTools)
	fmt.Fprintf(&b, "gaming = %t\n", c.Gaming)
	fmt.Fprintf(&b, "channel = %q\n", c.Channel)
	fmt.Fprintf(&b, "browser = %q\n", browser)
	fmt.Fprintf(&b, "editor = %q\n", c.Editor)
	return b.String()
}

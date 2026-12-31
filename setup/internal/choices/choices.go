// Package choices holds what the user picks in the installer TUI: the
// embedded bootc variant/channel, the whole target disk, encryption, and
// user/locale/timezone/keyboard, plus the desktop defaults handed to the
// first-login wizard. Secrets (user password, LUKS passphrase) are never
// part of Choices and are never persisted; see steps.Secrets.
package choices

import (
	"fmt"
	"regexp"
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

// Variants mirror images/variants.json (the matrix authority). The
// installer only offers variants actually embedded in the ISO; see
// internal/images.
var Variants = []Option{
	{"fristad", "Fristad (desktop)"},
	{"fristad-nvidia", "Fristad NVIDIA (desktop)"},
	{"fristad-gaming", "Fristad Gaming (CachyOS kernel)"},
	{"fristad-nvidia-gaming", "Fristad NVIDIA Gaming (CachyOS kernel)"},
	{"fristad-server", "Fristad Server (headless, agent-driven)"},
	{"fristad-server-nvidia", "Fristad Server NVIDIA (headless)"},
}

// Locales, Timezones and Keymaps are curated installer lists; the full
// tz database / locale archive stays available after install.
var (
	Locales   = []string{"en_US.UTF-8", "en_CA.UTF-8", "en_GB.UTF-8", "fr_CA.UTF-8", "fr_FR.UTF-8", "de_DE.UTF-8", "es_ES.UTF-8", "pt_BR.UTF-8", "ja_JP.UTF-8"}
	Timezones = []string{"America/Toronto", "America/New_York", "America/Chicago", "America/Denver", "America/Los_Angeles", "America/Vancouver", "Europe/London", "Europe/Paris", "Europe/Berlin", "Asia/Tokyo", "Australia/Sydney", "UTC"}
	Keymaps   = []string{"us", "ca", "uk", "fr", "de", "es", "br", "jp106"}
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
	// Installer choices (Edward, 2026-12-31): live ISO, offline embedded
	// image, whole disk v1, LUKS default on with optional TPM2/recovery.
	Variant     string `json:"variant"`
	Channel     string `json:"channel"`
	Disk        string `json:"disk"` // whole-disk device, e.g. /dev/nvme0n1
	Hostname    string `json:"hostname"`
	Username    string `json:"username"`
	Locale      string `json:"locale"`
	Timezone    string `json:"timezone"`
	Keymap      string `json:"keymap"`
	LUKS        bool   `json:"luks"`
	TPM2        bool   `json:"tpm2"`
	RecoveryKey bool   `json:"recovery_key"`
	// Desktop defaults for the first-login wizard.
	Theme    string   `json:"theme"`
	Editor   string   `json:"editor"`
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
		Variant:  "fristad",
		Channel:  "stable",
		Hostname: "fristad",
		Username: "fristad",
		Locale:   "en_US.UTF-8",
		Timezone: "America/Toronto",
		Keymap:   "us",
		LUKS:     true,
		Theme:    "tokyo-night",
		Editor:   "nvim",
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
var (
	usernameRE = regexp.MustCompile(`^[a-z_][a-z0-9_-]{0,31}$`)
	hostnameRE = regexp.MustCompile(`^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$`)
)

func (c Choices) Validate() error {
	if !hasValue(Variants, c.Variant) {
		return fmt.Errorf("unknown variant %q", c.Variant)
	}
	if !strings.HasPrefix(c.Disk, "/dev/") || strings.Contains(c.Disk, " ") {
		return fmt.Errorf("target disk %q is not a whole-disk device path", c.Disk)
	}
	if !hostnameRE.MatchString(c.Hostname) {
		return fmt.Errorf("invalid hostname %q", c.Hostname)
	}
	if !usernameRE.MatchString(c.Username) || c.Username == "root" {
		return fmt.Errorf("invalid username %q", c.Username)
	}
	if !slices.Contains(Locales, c.Locale) {
		return fmt.Errorf("unknown locale %q", c.Locale)
	}
	if !slices.Contains(Timezones, c.Timezone) {
		return fmt.Errorf("unknown timezone %q", c.Timezone)
	}
	if !slices.Contains(Keymaps, c.Keymap) {
		return fmt.Errorf("unknown keymap %q", c.Keymap)
	}
	if (c.TPM2 || c.RecoveryKey) && !c.LUKS {
		return fmt.Errorf("TPM2/recovery key need LUKS enabled")
	}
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
	fmt.Fprintf(&b, "variant = %q\n", c.Variant)
	fmt.Fprintf(&b, "hostname = %q\n", c.Hostname)
	fmt.Fprintf(&b, "username = %q\n", c.Username)
	fmt.Fprintf(&b, "locale = %q\n", c.Locale)
	fmt.Fprintf(&b, "timezone = %q\n", c.Timezone)
	fmt.Fprintf(&b, "keymap = %q\n", c.Keymap)
	return b.String()
}

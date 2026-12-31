package choices

import (
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strings"
	"testing"
)

func repoFile(t *testing.T, rel ...string) string {
	t.Helper()
	return filepath.Join(append([]string{"..", "..", ".."}, rel...)...)
}

func TestDefaultIsValid(t *testing.T) {
	c := Default()
	c.Disk = "/dev/nvme0n1"
	if err := c.Validate(); err != nil {
		t.Fatal(err)
	}
}

func TestValidateRejectsUnknowns(t *testing.T) {
	for name, mutate := range map[string]func(*Choices){
		"theme":   func(c *Choices) { c.Theme = "nope" },
		"editor":  func(c *Choices) { c.Editor = "ed" },
		"channel": func(c *Choices) { c.Channel = "nightly" },
		"flatpak": func(c *Choices) { c.Flatpaks = []string{"evil.App"} },
		"agent":   func(c *Choices) { c.AIAgents = []string{"rm"} },
		"variant": func(c *Choices) { c.Variant = "fristad-ultra" },
		"disk":    func(c *Choices) { c.Disk = "nvme0n1" },
		"user":    func(c *Choices) { c.Username = "Root User" },
		"host":    func(c *Choices) { c.Hostname = "-bad-" },
		"tpm":     func(c *Choices) { c.LUKS, c.TPM2 = false, true },
	} {
		c := Default()
		c.Disk = "/dev/sda"
		mutate(&c)
		if c.Validate() == nil {
			t.Errorf("%s: expected an error", name)
		}
	}
}

func TestThemeName(t *testing.T) {
	if got := ThemeName("tokyo-night"); got != "Tokyo Night" {
		t.Fatalf("got %q", got)
	}
	if got := ThemeName("nord"); got != "Nord" {
		t.Fatalf("got %q", got)
	}
}

func TestHandoffMatchesWizardDialect(t *testing.T) {
	c := Default()
	c.Gaming = true
	c.Flatpaks = []string{"com.discordapp.Discord"}
	got := c.Handoff()
	for _, want := range []string{
		`theme = "Tokyo Night"`, `flatpaks = "com.discordapp.Discord"`, "dev_tools = true",
		"gaming = true", `browser = "keep"`, `editor = "nvim"`, `channel = "stable"`,
	} {
		if !strings.Contains(got, want+"\n") {
			t.Errorf("handoff lacks %q:\n%s", want, got)
		}
	}
}

// The wizard owns the allowlists; the Go lists must not drift from them.
func TestListsMatchWizardAndThemes(t *testing.T) {
	data, err := os.ReadFile(repoFile(t, "bin", "fristad-first-boot-wizard"))
	if err != nil {
		t.Skip("wizard not in tree:", err)
	}
	src := string(data)
	array := func(name string) []string {
		m := regexp.MustCompile(`(?s)` + name + `=\((.*?)\)`).FindStringSubmatch(src)
		if m == nil {
			t.Fatalf("wizard has no %s array", name)
		}
		return strings.Fields(m[1])
	}
	if got := array("EDITOR_CHOICES"); !slices.Equal(got, Editors) {
		t.Errorf("editors drifted: wizard %v, setup %v", got, Editors)
	}
	if got := array("CHANNEL_CHOICES"); !slices.Equal(got, Channels) {
		t.Errorf("channels drifted: wizard %v, setup %v", got, Channels)
	}
	var ids []string
	for _, f := range Flatpaks {
		ids = append(ids, f.Value)
	}
	if got := array("FLATPAK_APPS"); !slices.Equal(got, ids) {
		t.Errorf("flatpaks drifted: wizard %v, setup %v", got, ids)
	}

	entries, err := os.ReadDir(repoFile(t, "themes"))
	if err != nil {
		t.Fatal(err)
	}
	var dirs []string
	for _, e := range entries {
		if e.IsDir() && e.Name() != "wallpapers" {
			dirs = append(dirs, e.Name())
		}
	}
	slices.Sort(dirs)
	want := slices.Clone(Themes)
	slices.Sort(want)
	if !slices.Equal(dirs, want) {
		t.Errorf("themes drifted: themes/ has %v, setup has %v", dirs, want)
	}
}

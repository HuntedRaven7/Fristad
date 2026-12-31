// Package images discovers the bootc images embedded in the live ISO.
// The installer is offline (Edward, 2026-12-31): it never pulls, so the
// variant/channel picker only offers what the ISO actually carries.
package images

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// DefaultDir is where iso/build-iso.sh embeds images in the live system.
// /opt, not /run: archiso mounts tmpfs over /run.
const DefaultDir = "/opt/fristad/images"

// Embedded is one image archive in the ISO.
type Embedded struct {
	Variant string `json:"variant"`
	Channel string `json:"channel"`
	File    string `json:"file"` // base name inside the images dir
	SHA256  string `json:"sha256,omitempty"`
}

// Ref is the registry reference updates will follow after install.
func (e Embedded) Ref() string {
	return "ghcr.io/huntedraven7/" + e.Variant + ":" + e.Channel
}

// Path is the archive path inside dir.
func (e Embedded) Path(dir string) string { return filepath.Join(dir, e.File) }

type manifest struct {
	Schema int        `json:"schema"`
	Images []Embedded `json:"images"`
}

// Load reads manifest.json in dir, falling back to scanning for
// <variant>_<channel>.oci archives so a hand-built ISO still works.
func Load(dir string) ([]Embedded, error) {
	data, err := os.ReadFile(filepath.Join(dir, "manifest.json"))
	if err == nil {
		var m manifest
		if err := json.Unmarshal(data, &m); err != nil {
			return nil, fmt.Errorf("parse %s: %w", filepath.Join(dir, "manifest.json"), err)
		}
		for _, e := range m.Images {
			if e.Variant == "" || e.Channel == "" || e.File == "" || filepath.Base(e.File) != e.File {
				return nil, fmt.Errorf("embedded image manifest entry %+v is incomplete", e)
			}
		}
		return sorted(m.Images), nil
	}
	if !os.IsNotExist(err) {
		return nil, err
	}
	entries, err := os.ReadDir(dir)
	if err != nil {
		return nil, err
	}
	var out []Embedded
	for _, en := range entries {
		name := en.Name()
		if en.IsDir() || !strings.HasSuffix(name, ".oci") {
			continue
		}
		variant, channel, ok := strings.Cut(strings.TrimSuffix(name, ".oci"), "_")
		if ok && variant != "" && channel != "" {
			out = append(out, Embedded{Variant: variant, Channel: channel, File: name})
		}
	}
	return sorted(out), nil
}

func sorted(in []Embedded) []Embedded {
	sort.Slice(in, func(i, j int) bool {
		if in[i].Variant != in[j].Variant {
			return in[i].Variant < in[j].Variant
		}
		return in[i].Channel < in[j].Channel
	})
	return in
}

// Find returns the embedded image for variant/channel, if present.
func Find(list []Embedded, variant, channel string) (Embedded, bool) {
	for _, e := range list {
		if e.Variant == variant && e.Channel == channel {
			return e, true
		}
	}
	return Embedded{}, false
}

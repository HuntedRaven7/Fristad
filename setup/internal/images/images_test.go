package images

import (
	"os"
	"path/filepath"
	"testing"
)

func TestLoadManifestAndFind(t *testing.T) {
	dir := t.TempDir()
	manifest := `{"schema":1,"images":[{"variant":"fristad-gaming","channel":"testing","file":"fristad-gaming_testing.oci","sha256":"abc"}]}`
	if err := os.WriteFile(filepath.Join(dir, "manifest.json"), []byte(manifest), 0o644); err != nil {
		t.Fatal(err)
	}
	list, err := Load(dir)
	if err != nil || len(list) != 1 {
		t.Fatalf("%v %+v", err, list)
	}
	e, ok := Find(list, "fristad-gaming", "testing")
	if !ok || e.Ref() != "ghcr.io/huntedraven7/fristad-gaming:testing" {
		t.Fatalf("%+v %v", e, ok)
	}
	if _, ok := Find(list, "fristad", "stable"); ok {
		t.Fatal("found image that is not embedded")
	}
}

func TestLoadScansArchivesWithoutManifest(t *testing.T) {
	dir := t.TempDir()
	for _, name := range []string{"fristad_stable.oci", "notes.txt"} {
		if err := os.WriteFile(filepath.Join(dir, name), []byte("x"), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	list, err := Load(dir)
	if err != nil || len(list) != 1 || list[0].Variant != "fristad" || list[0].Channel != "stable" {
		t.Fatalf("%v %+v", err, list)
	}
}

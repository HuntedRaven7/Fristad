package ui

import (
	"testing"

	tea "github.com/charmbracelet/bubbletea"

	"github.com/HuntedRaven7/Fristad/setup/internal/choices"
	"github.com/HuntedRaven7/Fristad/setup/internal/disks"
	"github.com/HuntedRaven7/Fristad/setup/internal/images"
)

func testForm() *form {
	embedded := []images.Embedded{
		{Variant: "fristad", Channel: "stable", File: "fristad_stable.oci"},
		{Variant: "fristad-gaming", Channel: "testing", File: "fristad-gaming_testing.oci"},
	}
	candidates := []disks.Disk{{Path: "/dev/nvme0n1", SizeBytes: 512 << 30, Model: "SSD"}}
	return newForm(choices.Default(), embedded, candidates)
}

func TestFormDefaultsToEmbeddedAndDisk(t *testing.T) {
	f := testForm()
	c := f.choices()
	if c.Disk != "/dev/nvme0n1" || !c.LUKS {
		t.Fatalf("got %+v", c)
	}
	if err := c.Validate(); err != nil {
		t.Fatal(err)
	}
	// Variant picker only offers embedded variants.
	for _, r := range f.rows {
		if r.label == "Variant" && len(r.options) != 2 {
			t.Fatalf("variant options %+v", r.options)
		}
	}
}

func TestFormEditsAndSecrets(t *testing.T) {
	f := testForm()
	// Variant -> gaming, channel stays stable (not embedded for gaming;
	// validation of embedded pairing happens in verify-embedded).
	f.cursor = 0
	f.cycle(1)
	for i, r := range f.rows {
		switch r.group {
		case "hostname":
			f.cursor = i
			for range r.value {
				f.typeRune("backspace")
			}
			for _, ch := range "box" {
				f.typeRune(string(ch))
			}
		case "userpass", "userpass2":
			f.cursor = i
			for _, ch := range "user-password" {
				f.typeRune(string(ch))
			}
		case "lukspass", "lukspass2":
			f.cursor = i
			for _, ch := range "luks-passphrase" {
				f.typeRune(string(ch))
			}
		case "tpm2", "recovery":
			f.cursor = i
			f.toggle()
		}
	}
	c := f.choices()
	if c.Variant != "fristad-gaming" || !c.Gaming || c.Hostname != "box" || !c.TPM2 || !c.RecoveryKey {
		t.Fatalf("got %+v", c)
	}
	s, err := f.secrets(c)
	if err != nil || s.UserPassword != "user-password" || s.LUKSPassphrase != "luks-passphrase" {
		t.Fatalf("%+v %v", s, err)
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
	s.Write([]byte("o\nthree\nfour\n"))
	if a, b := <-ch, <-ch; a != lineMsg("one") || b != lineMsg("two") {
		t.Fatalf("got %v %v", a, b)
	}
}

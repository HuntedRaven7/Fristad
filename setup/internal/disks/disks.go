// Package disks discovers whole-disk install targets from lsblk JSON.
// The installer is whole-disk only in v1 (Edward, 2026-12-31): no manual
// partitioning, and the live medium itself is never offered.
package disks

import (
	"encoding/json"
	"fmt"
	"sort"
	"strings"
)

// Disk is one candidate target.
type Disk struct {
	Path      string // /dev/nvme0n1
	Model     string
	SizeBytes uint64
	Removable bool
}

func (d Disk) Label() string {
	gib := float64(d.SizeBytes) / (1 << 30)
	kind := ""
	if d.Removable {
		kind = ", removable"
	}
	return fmt.Sprintf("%s  %.0f GiB  %s%s", d.Path, gib, strings.TrimSpace(d.Model), kind)
}

// MinSizeBytes is the smallest disk the installer will offer. The image,
// ESP, snapshots and updates need real room; smaller is a footgun.
const MinSizeBytes = 32 << 30

type lsblk struct {
	BlockDevices []device `json:"blockdevices"`
}

type device struct {
	Name       string   `json:"name"`
	Path       string   `json:"path"`
	Type       string   `json:"type"`
	Size       uint64   `json:"size"`
	Model      string   `json:"model"`
	RM         bool     `json:"rm"`
	Mountpoint *string  `json:"mountpoint"`
	Children   []device `json:"children"`
}

// ParseCandidates extracts installable whole disks from
// `lsblk --json --bytes -o NAME,PATH,TYPE,SIZE,MODEL,RM,MOUNTPOINT`.
// A disk is excluded when it (or any child) is mounted at a live-medium
// path (archiso) or as the running root, or is below MinSizeBytes.
func ParseCandidates(out []byte) ([]Disk, error) {
	var l lsblk
	if err := json.Unmarshal(out, &l); err != nil {
		return nil, fmt.Errorf("parse lsblk output: %w", err)
	}
	var disks []Disk
	for _, d := range l.BlockDevices {
		if d.Type != "disk" || d.Size < MinSizeBytes || isLive(d) {
			continue
		}
		path := d.Path
		if path == "" {
			path = "/dev/" + d.Name
		}
		disks = append(disks, Disk{Path: path, Model: d.Model, SizeBytes: d.Size, Removable: d.RM})
	}
	sort.Slice(disks, func(i, j int) bool { return disks[i].Path < disks[j].Path })
	return disks, nil
}

func isLive(d device) bool {
	if d.Mountpoint != nil && isLiveMount(*d.Mountpoint) {
		return true
	}
	for _, c := range d.Children {
		if isLive(c) {
			return true
		}
	}
	return false
}

func isLiveMount(m string) bool {
	return m == "/" || strings.HasPrefix(m, "/run/archiso") ||
		strings.HasPrefix(m, "/run/initramfs") || m == "/iso"
}

// PartitionPath returns the device path of partition n on disk,
// handling the nvme/mmcblk "p" separator.
func PartitionPath(disk string, n int) string {
	base := disk[strings.LastIndex(disk, "/")+1:]
	if len(base) > 0 && base[len(base)-1] >= '0' && base[len(base)-1] <= '9' {
		return fmt.Sprintf("%sp%d", disk, n)
	}
	return fmt.Sprintf("%s%d", disk, n)
}

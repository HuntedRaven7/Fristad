package disks

import "testing"

func TestParseCandidatesExcludesLiveAndSmall(t *testing.T) {
	out := []byte(`{"blockdevices":[
		{"name":"nvme0n1","path":"/dev/nvme0n1","type":"disk","size":512110190592,"model":"SSD","rm":false,"mountpoint":null,"children":[{"name":"nvme0n1p2","type":"part","size":1,"mountpoint":"/home"}]},
		{"name":"sda","path":"/dev/sda","type":"disk","size":64000000000,"model":"USB","rm":true,"mountpoint":null,"children":[{"name":"sda1","type":"part","size":1,"mountpoint":"/run/archiso/bootmnt"}]},
		{"name":"sdb","path":"/dev/sdb","type":"disk","size":8000000000,"model":"tiny","rm":true,"mountpoint":null},
		{"name":"loop0","path":"/dev/loop0","type":"loop","size":999999999999,"mountpoint":"/run/archiso/airootfs"}
	]}`)
	got, err := ParseCandidates(out)
	if err != nil {
		t.Fatal(err)
	}
	if len(got) != 1 || got[0].Path != "/dev/nvme0n1" {
		t.Fatalf("got %+v", got)
	}
}

func TestPartitionPath(t *testing.T) {
	for disk, want := range map[string]string{
		"/dev/sda": "/dev/sda2", "/dev/nvme0n1": "/dev/nvme0n1p2", "/dev/mmcblk0": "/dev/mmcblk0p1",
	} {
		n := 2
		if want == "/dev/mmcblk0p1" {
			n = 1
		}
		if got := PartitionPath(disk, n); got != want {
			t.Errorf("%s: got %s want %s", disk, got, want)
		}
	}
}

# Dev tooling and diagnostics

Commands for working on Fristad and for reporting problems with it.

## Dev VM: `scripts/dev-vm`

`scripts/dev-vm up <image_dir>` boots a Fristad VM image in QEMU with this checkout shared into the guest over 9p (mounted at `/mnt/fristad`), so edits on the host show up in the VM at once. `ssh`, `status` and `stop [--reset]` manage it. The image directory has the same layout `test/ci-vm` and `.github/workflows/vm-smoke.yml` take (`base.qcow2`, `vmlinuz`, `initrd`, `cmdline`). The base image is never written; the VM keeps a copy-on-write overlay under `$XDG_STATE_HOME/fristad/dev-vm`. Inside the guest, `fristad dev link /mnt/fristad` points Fristad at the shared checkout. No Fristad VM image is published yet (#8); until then, supply a locally built one.

## Upstream diff: `fristad dev upstream-diff`

Compares Fristad files with the `upstream` remote after replaying the rebrand script from `scripts/` over the upstream copy (the same one the cherry-pick procedure in `CONTRIBUTING.md` uses), so the diff holds real changes and not renames.

```bash
fristad dev upstream-diff --fetch bin/fristad-update   # diff one file
fristad dev upstream-diff --stat default/themed        # same / differs / upstream-only / fristad-only per file
fristad dev upstream-diff --ref upstream/quattro shell/Ui
```

It never changes the checkout. The default ref is `upstream/quattro`. Use it with the cherry-pick procedure in `CONTRIBUTING.md`.

## Bug report: `ujust bug-report`

`fristad bug report` writes `~/fristad-bug-report-<timestamp>.tar.gz` with a summary that matches the bug issue form (version and channel, system details), `doctor.json` from `fristad doctor --json`, `fristad-debug --print --no-sudo` output, recent pacman activity and failed units. Everything passes through one redaction filter first: the username, hostname, home paths, IPv4 (not loopback), IPv6 and MAC addresses, e-mail addresses, serial numbers, `token=`/`password:`-style values, `Authorization` headers and long random-looking strings. The filter is pattern based, so read the files before attaching. Nothing is uploaded; attach the bundle to the issue by hand. `--print` shows the summary only, and `fristad bug report --redact < file` runs the filter on any text.

## Known issues: `fristad known issues`

`default/fristad/known-issues.json` ships with Fristad. `ujust update` prints the entries that match the machine before it starts. An entry matches only when every selector it lists matches:

```json
{
  "id": "nvidia-flicker",
  "title": "Flicker on NVIDIA after suspend",
  "summary": "What happens, in one sentence.",
  "workaround": "What to do meanwhile.",
  "issue": "https://github.com/HuntedRaven7/Fristad/issues/123",
  "applies": {
    "since": "2027.01",
    "fixed": "2027.03",
    "channel": "stable",
    "platform": "x86",
    "dmi": "framework",
    "gpu": "nvidia",
    "cpu": "ryzen"
  }
}
```

`since` is inclusive and `fixed` exclusive, both CalVer. `dmi`, `gpu` and `cpu` are case-insensitive regular expressions against the DMI vendor and product, the `lspci` display lines and the CPU model. A dev checkout has no CalVer, so entries with a version range never match it. `fristad known issues --all` lists every entry.

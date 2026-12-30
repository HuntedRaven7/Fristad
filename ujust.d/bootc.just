# Show the current bootc deployment, image and rollback target
bootc-status:
  #!/usr/bin/env bash
  set -euo pipefail
  if ! command -v bootc >/dev/null 2>&1; then
    echo "bootc is not installed: this looks like a mutable-track system." >&2
    echo "See docs/bootc.md for the image track and rebase options." >&2
    exit 1
  fi
  bootc status || sudo bootc status

# Switch variant/channel, e.g. `ujust bootc-switch fristad-nvidia-gaming testing`
bootc-switch variant="fristad" channel="stable":
  #!/usr/bin/env bash
  set -euo pipefail
  case "{{variant}}" in
    fristad|fristad-nvidia|fristad-gaming|fristad-nvidia-gaming) ;;
    *) echo "unknown variant '{{variant}}' (fristad, fristad-nvidia, fristad-gaming, fristad-nvidia-gaming)" >&2; exit 2 ;;
  esac
  case "{{channel}}" in
    stable|testing) ;;
    *) echo "unknown channel '{{channel}}' (stable or testing)" >&2; exit 2 ;;
  esac
  if ! command -v bootc >/dev/null 2>&1; then
    echo "bootc is not installed: use the setup TUI bootc mode to install an image first." >&2
    exit 1
  fi
  image="ghcr.io/huntedraven7/{{variant}}:{{channel}}"
  echo "Switching to $image (takes effect on reboot; rollback stays available)"
  sudo bootc switch "$image"

# Update everything: uupd when present, else bootc+Flatpak, else mutable track
update-all:
  #!/usr/bin/env bash
  set -euo pipefail
  if command -v uupd >/dev/null 2>&1; then
    exec uupd
  fi
  if command -v bootc >/dev/null 2>&1; then
    sudo bootc upgrade
    if command -v flatpak >/dev/null 2>&1; then
      flatpak update -y
    fi
    echo "Reboot to apply the new deployment (rollback: bootc rollback)."
  else
    exec fristad-update
  fi

# Menu badge check: exit 0 = newer image ready, 1 = up to date, 2 = unknown
check-image-badge:
  #!/usr/bin/env bash
  set -uo pipefail
  # Logic: read the booted image reference + digest from `bootc status
  # --json`, fetch the published digest for the same reference with
  # skopeo, and compare. Any missing tool/field/network failure is
  # "unknown" (exit 2), never a false badge. Sends nothing about the
  # user; see docs/privacy.md. Stub until first publish: the digest
  # field names must be confirmed against a real deployment.
  if ! command -v bootc >/dev/null 2>&1 || ! command -v skopeo >/dev/null 2>&1; then
    echo "unknown: bootc/skopeo not available"
    exit 2
  fi
  status_json="$(bootc status --json 2>/dev/null || sudo -n bootc status --json 2>/dev/null)" || {
    echo "unknown: cannot read bootc status"
    exit 2
  }
  read -r image_ref current_digest < <(printf '%s' "$status_json" | python3 -c '
  import json, sys
  def walk(node):
      if isinstance(node, dict):
          for key, value in node.items():
              yield key, value
              yield from walk(value)
      elif isinstance(node, list):
          for item in node:
              yield from walk(item)
  fields = dict(walk(json.load(sys.stdin)))
  ref = fields.get("image") or fields.get("imageReference") or ""
  digest = fields.get("imageDigest") or fields.get("digest") or ""
  print(ref, digest)
  ') || { echo "unknown: cannot parse bootc status"; exit 2; }
  if [ -z "${image_ref:-}" ] || [ -z "${current_digest:-}" ]; then
    echo "unknown: booted image reference/digest not found"
    exit 2
  fi
  remote_digest="$(skopeo inspect --no-tags "docker://$image_ref" 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get("Digest",""))')" || remote_digest=""
  if [ -z "$remote_digest" ]; then
    echo "unknown: cannot fetch published digest for $image_ref"
    exit 2
  fi
  if [ "$remote_digest" != "$current_digest" ]; then
    echo "update available: $image_ref"
    exit 0
  fi
  echo "up to date: $image_ref"
  exit 1

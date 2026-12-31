#!/bin/bash
# Build the Fristad live installer ISO with embedded bootc image(s).
# Installation is offline, so every variant/channel the TUI may offer
# must be embedded here; the picker only shows manifest entries.
#
# Usage: iso/build-iso.sh [variant:channel ...]
#   default: fristad:stable
#   example: iso/build-iso.sh fristad:stable fristad-gaming:stable
# Needs: go, podman, mkarchiso (archiso), python3, root or fakeroot for
# mkarchiso. Images are pulled at build time only, never at install time.
set -euo pipefail

cd "$(dirname "$0")/.."
variants=("$@")
if (( ${#variants[@]} == 0 )); then
  variants=("fristad:stable")
fi

images_dir="iso/airootfs/opt/fristad/images"
mkdir -p "$images_dir" iso/airootfs/usr/local/bin

echo "==> building fristad-installer"
(cd setup && CGO_ENABLED=0 go build -trimpath -ldflags "-X main.version=${FRISTAD_VERSION:-dev}" \
  -o ../iso/airootfs/usr/local/bin/fristad-installer .)

manifest_entries=()
for spec in "${variants[@]}"; do
  variant=${spec%%:*}
  channel=${spec##*:}
  ref="ghcr.io/huntedraven7/${variant}:${channel}"
  file="${variant}_${channel}.oci"
  echo "==> embedding $ref"
  podman pull "$ref"
  podman save --format oci-archive -o "$images_dir/$file" "$ref"
  sha=$(sha256sum "$images_dir/$file" | cut -d' ' -f1)
  manifest_entries+=("{\"variant\":\"$variant\",\"channel\":\"$channel\",\"file\":\"$file\",\"sha256\":\"$sha\"}")
done

printf '{"schema":1,"images":[%s]}\n' "$(IFS=,; echo "${manifest_entries[*]}")" \
  > "$images_dir/manifest.json"
echo "==> manifest:"
cat "$images_dir/manifest.json"

echo "==> mkarchiso"
mkdir -p iso/out
mkarchiso -v -w iso/work -o iso/out iso
ls -lh iso/out/

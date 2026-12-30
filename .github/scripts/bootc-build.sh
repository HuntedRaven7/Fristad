#!/bin/bash
# Build one bootc variant/channel and run `bootc container lint` on it.
# Called by .github/workflows/bootc-build.yml per matrix entry.
#
# Env: VARIANT, CHANNEL, IMAGE (GHCR basename), CONTAINERFILE (may be
# empty), BUILD_ARGS (JSON object string), IMAGE_OWNER (GHCR owner),
# COMMON_IMAGE (optional override for the common layer ref).
# Outputs ($GITHUB_OUTPUT): built, local_image, remote_image,
# common_image.
#
# If no Containerfile exists yet (slice 1 not landed), warn and exit 0
# with built=false so downstream publish/scan steps skip instead of the
# whole workflow going red on a missing file.
set -euo pipefail

: "${VARIANT:?}" "${CHANNEL:?}" "${IMAGE:?}"
BUILD_ARGS=${BUILD_ARGS:-'{}'}
IMAGE_OWNER=${IMAGE_OWNER:-huntedraven7}
local_image="localhost/${IMAGE}:${CHANNEL}"
remote_image="ghcr.io/${IMAGE_OWNER,,}/${IMAGE}:${CHANNEL}"

emit() {
  echo "$1=$2"
  if [[ -n ${GITHUB_OUTPUT:-} ]]; then
    echo "$1=$2" >>"$GITHUB_OUTPUT"
  fi
}
emit local_image "$local_image"
emit remote_image "$remote_image"

containerfile=${CONTAINERFILE:-}
if [[ -z $containerfile ]]; then
  for candidate in \
    "images/${VARIANT}/Containerfile" \
    "images/Containerfile" \
    "Containerfile"; do
    if [[ -f $candidate ]]; then
      containerfile=$candidate
      break
    fi
  done
fi
if [[ -z $containerfile || ! -f $containerfile ]]; then
  echo "::warning title=No Containerfile::No Containerfile for variant '${VARIANT}' yet (looked in images/${VARIANT}/, images/, repo root); skipping build until slice 1 lands."
  emit built false
  exit 0
fi

# Build context: the Containerfile's directory's parent when it lives in
# images/<variant>/, else repo root, so COPY paths can reach
# build_files/ and system_files/ at the top level either way.
context=.
build_args=(
  --build-arg "VARIANT=${VARIANT}"
  --build-arg "CHANNEL=${CHANNEL}"
  --build-arg "STREAM=${CHANNEL}"
)
while IFS= read -r kv; do
  [[ -n $kv ]] && build_args+=(--build-arg "$kv")
done < <(python3 -c '
import json, os, sys
for k, v in sorted(json.loads(os.environ.get("BUILD_ARGS") or "{}").items()):
    print(f"{k}={v}")
')

# Common layer (#58): the desktop Containerfile copies
# ghcr.io/<owner>/common:<channel> in as its config tree, channel
# matched. common:testing is published from main; common:stable only
# exists after a CalVer tag promotes a tested digest
# (docs/common-layer.md), so the stable tag may not be pullable yet.
# Fallback, loudly: build common locally from common/Containerfile at
# this commit and consume that. Never silently substitute the other
# channel's layer — a stable image must not ship testing config.
common_image=${COMMON_IMAGE:-"ghcr.io/${IMAGE_OWNER,,}/common:${CHANNEL}"}
if podman pull "$common_image"; then
  echo "Consuming published common layer ${common_image}"
elif [[ -f common/Containerfile ]]; then
  echo "::warning title=Common layer not published::${common_image} is not pullable (common:${CHANNEL} may not be promoted yet); building common locally from common/Containerfile at this commit instead."
  common_image="localhost/fristad-common:${CHANNEL}"
  podman build \
    --file common/Containerfile \
    --tag "$common_image" \
    --label "org.opencontainers.image.source=https://github.com/${GITHUB_REPOSITORY:-HuntedRaven7/Fristad}" \
    .
else
  echo "::error title=Common layer unavailable::${common_image} is not pullable and common/Containerfile does not exist to build it locally."
  emit built false
  exit 1
fi
emit common_image "$common_image"
build_args+=(--build-arg "COMMON_IMAGE=${common_image}")

echo "Building ${local_image} from ${containerfile} (context ${context}, common ${common_image})"
podman build \
  --file "$containerfile" \
  --tag "$local_image" \
  --label "org.opencontainers.image.title=${IMAGE}" \
  --label "org.opencontainers.image.source=https://github.com/${GITHUB_REPOSITORY:-HuntedRaven7/Fristad}" \
  --label "zip.tarxz.edward.fristad.variant=${VARIANT}" \
  --label "zip.tarxz.edward.fristad.channel=${CHANNEL}" \
  "${build_args[@]}" \
  "$context"

# bootc's own image lint: catches missing /sysroot, bad rootfs layout,
# non-ostree-ready content, etc. Blocking on purpose (slice 1 gate);
# if bootc is absent from the image this fails, which is the point.
echo "Running bootc container lint on ${local_image}"
podman run --rm "$local_image" bootc container lint

emit built true
podman images "$local_image"

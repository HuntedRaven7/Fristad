#!/bin/bash
# Build one bootc image/channel: a final variant (default, then
# `bootc container lint` on it) or a base substrate image
# (TARGET=base: fristad-base / fristad-base-gaming, the shared
# Arch+kernel+bootc layer final variants build FROM).
# Called by .github/workflows/bootc-build.yml per matrix entry
# (.github/scripts/bootc-matrix.py; --target base for base entries).
#
# Env: VARIANT, CHANNEL, IMAGE (GHCR basename), CONTAINERFILE (may be
# empty), BUILD_ARGS (JSON object string), IMAGE_OWNER (GHCR owner),
# TARGET (final|base, default final), BASE (base image basename for
# a final variant, from the matrix; derived from the variant name
# when unset), COMMON_IMAGE / PACKAGES_IMAGE / BASE_IMAGE (optional
# layer ref overrides), BUILDER_IMAGE (optional builder ref override),
# PACKAGES_IMAGE_REF / BASE_IMAGE_REF (digest refs from the upstream
# packages/base jobs in the same run; these win over the *_IMAGE
# overrides and are stamped into the image as
# /usr/lib/fristad/{packages,base}-pin), ARCH_IMAGE (optional base
# stage root override).
# Outputs ($GITHUB_OUTPUT): built, local_image, remote_image,
# target, common_image, builder_image, packages_image, base_image.
#
# Staged build, in-run: builder -> packages -> base -> final. An
# upstream layer is pulled ONLY when its ref was explicitly handed
# to this job (a *_REF digest from an upstream job in the same run,
# or a *_IMAGE override). With no explicit ref the layer is built
# locally in this job at this commit — never pulled by its mutable
# GHCR channel tag, which may not be published yet (403 on first
# publish) or may be stale relative to this commit. An explicit ref
# that is not pullable also falls back to the local build, with a
# warning naming the ref (the local build is NOT that digest).
#
# A missing Containerfile is a failed build, not a skip: exit
# non-zero so the job goes red instead of green-with-nothing-built.
set -euo pipefail

: "${VARIANT:?}" "${CHANNEL:?}" "${IMAGE:?}"
BUILD_ARGS=${BUILD_ARGS:-'{}'}
IMAGE_OWNER=${IMAGE_OWNER:-huntedraven7}
TARGET=${TARGET:-final}
if [[ $TARGET != "final" && $TARGET != "base" ]]; then
  echo "::error title=Bad TARGET::TARGET must be final or base, got '${TARGET}'."
  exit 1
fi
# Base basename for a final variant (matrix "base"); gaming variants
# build FROM fristad-base-gaming (CachyOS kernel/repo), the rest
# from fristad-base. For TARGET=base the variant IS the base.
if [[ $TARGET == "base" ]]; then
  base_name=${BASE:-$VARIANT}
elif [[ -n ${BASE:-} ]]; then
  base_name=$BASE
elif [[ $VARIANT == *gaming* ]]; then
  base_name=fristad-base-gaming
else
  base_name=fristad-base
fi
# Kernel for a locally built base fallback: BUILD_ARGS wins, else
# derive from the base/variant name the same way variants.json does.
kernel=$(python3 -c '
import json, os
print(json.loads(os.environ.get("BUILD_ARGS") or "{}").get("KERNEL") or "")
')
if [[ -z $kernel ]]; then
  if [[ $base_name == *gaming* ]]; then
    kernel=linux-cachyos
  else
    kernel=linux
  fi
fi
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
emit target "$TARGET"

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
  echo "::error title=No Containerfile::No Containerfile for variant '${VARIANT}' (looked in images/${VARIANT}/, images/, repo root); nothing was built."
  emit built false
  exit 1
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

# True when $1 is already in local storage (a localhost/* tag built
# earlier in this job, or a pulled digest); pulling those is a
# pointless registry round-trip that 403s for unpublished names.
image_present() {
  podman image exists "$1"
}

# Common layer (#58): the desktop Containerfile copies the common
# config tree in, channel matched. Staged in-run like every other
# layer: build common locally from common/Containerfile at this
# commit unless COMMON_IMAGE explicitly hands this job a ref to
# pull. Never silently substitute the other channel's layer — a
# stable image must not ship testing config.
common_default="ghcr.io/${IMAGE_OWNER,,}/common:${CHANNEL}"
common_image=${COMMON_IMAGE:-$common_default}
if [[ $TARGET == "base" ]]; then
  # The base stage does not consume common; do not pull or build it.
  echo "TARGET=base: skipping common layer (base substrate only)"
  common_image=""
elif [[ -n ${COMMON_IMAGE:-} ]] && { image_present "$common_image" || podman pull "$common_image"; }; then
  echo "Consuming common layer ${common_image}"
elif [[ -f common/Containerfile ]]; then
  if [[ -n ${COMMON_IMAGE:-} ]]; then
    echo "::warning title=Common layer not pullable::${common_image} is not pullable; building common locally from common/Containerfile at this commit instead (the local build is not that ref/digest)."
  else
    echo "Building common layer locally in-job (staged; not pulling ${common_default})"
  fi
  common_image="localhost/fristad-common:${CHANNEL}"
  if ! image_present "$common_image"; then
    podman build \
      --file common/Containerfile \
      --tag "$common_image" \
      --label "org.opencontainers.image.source=https://github.com/${GITHUB_REPOSITORY:-HuntedRaven7/Fristad}" \
      .
  fi
elif podman pull "$common_image"; then
  echo "Consuming published common layer ${common_image}"
else
  echo "::error title=Common layer unavailable::${common_image} is not pullable and common/Containerfile does not exist to build it locally."
  emit built false
  exit 1
fi
emit common_image "$common_image"
if [[ -n $common_image ]]; then
  build_args+=(--build-arg "COMMON_IMAGE=${common_image}")
fi

# Builder + packages layers (ADR-0008), staged in-run:
# builder/Containerfile -> packages/Containerfile (BUILDER_IMAGE).
# The packages Containerfile's default BUILDER_IMAGE is the GHCR
# channel tag, which does not exist before first publish — pulling
# it is the 403 this staging exists to avoid. So a local packages
# build always gets an explicit BUILDER_IMAGE: the override when
# handed one, otherwise a builder built locally in this job.
builder_image=${BUILDER_IMAGE:-}
build_packages_locally() {
  if [[ -z $builder_image ]]; then
    builder_image="localhost/fristad-builder:${CHANNEL}"
    if ! image_present "$builder_image"; then
      echo "Building builder image locally in-job (staged; not pulling ghcr.io/${IMAGE_OWNER,,}/fristad-builder:${CHANNEL})"
      builder_build_args=()
      if [[ -n ${ARCH_IMAGE:-} ]]; then
        builder_build_args+=(--build-arg "ARCH_IMAGE=${ARCH_IMAGE}")
      fi
      podman build \
        --file builder/Containerfile \
        --tag "$builder_image" \
        --label "org.opencontainers.image.source=https://github.com/${GITHUB_REPOSITORY:-HuntedRaven7/Fristad}" \
        "${builder_build_args[@]}" \
        .
    fi
  elif ! image_present "$builder_image"; then
    podman pull "$builder_image"
  fi
  echo "Building packages layer locally in-job from packages/Containerfile (builder ${builder_image})"
  packages_image="localhost/fristad-packages:${CHANNEL}"
  if ! image_present "$packages_image"; then
    podman build \
      --file packages/Containerfile \
      --build-arg "BUILDER_IMAGE=${builder_image}" \
      --tag "$packages_image" \
      --label "org.opencontainers.image.source=https://github.com/${GITHUB_REPOSITORY:-HuntedRaven7/Fristad}" \
      .
  fi
}

packages_explicit=${PACKAGES_IMAGE_REF:-${PACKAGES_IMAGE:-}}
packages_image=$packages_explicit
if [[ -n $packages_explicit ]] && { image_present "$packages_image" || podman pull "$packages_image"; }; then
  echo "Consuming packages layer ${packages_image}"
elif [[ -f packages/Containerfile && -f builder/Containerfile ]]; then
  if [[ -n $packages_explicit ]]; then
    echo "::warning title=Packages layer not pullable::${packages_explicit} is not pullable; building builder+packages locally at this commit instead (the local build is not that ref/digest)."
  fi
  build_packages_locally
else
  echo "::error title=Packages layer unavailable::No explicit packages ref was handed to this job and packages/Containerfile + builder/Containerfile do not both exist to build it locally."
  emit built false
  exit 1
fi
emit builder_image "$builder_image"
emit packages_image "$packages_image"
build_args+=(
  --build-arg "PACKAGES_IMAGE=${packages_image}"
  --build-arg "PACKAGES_IMAGE_REF=${packages_image}"
)
if [[ -n ${ARCH_IMAGE:-} ]]; then
  build_args+=(--build-arg "ARCH_IMAGE=${ARCH_IMAGE}")
fi

# Base layer (final only), staged in-run: BASE_IMAGE_REF (digest
# from the base job in this run) wins, then BASE_IMAGE. With no
# explicit ref, build --target base locally in this job — never
# pull the base's GHCR channel tag, unpublished before first
# publish and stale relative to this commit after it.
base_image=""
if [[ $TARGET == "final" ]]; then
  base_explicit=${BASE_IMAGE_REF:-${BASE_IMAGE:-}}
  base_image=$base_explicit
  if [[ -n $base_explicit ]] && { image_present "$base_image" || podman pull "$base_image"; }; then
    echo "Consuming base image ${base_image}"
  else
    if [[ -n $base_explicit ]]; then
      echo "::warning title=Base image not pullable::${base_explicit} is not pullable; building ${base_name} locally (--target base) at this commit instead (the local build is not that ref/digest)."
    else
      echo "Building ${base_name} locally in-job (staged; not pulling ghcr.io/${IMAGE_OWNER,,}/${base_name}:${CHANNEL})"
    fi
    base_image="localhost/${base_name}:${CHANNEL}"
    base_build_args=(
      --build-arg "CHANNEL=${CHANNEL}"
      --build-arg "KERNEL=${kernel}"
      --build-arg "BASE_VARIANT=${base_name}"
      --build-arg "PACKAGES_IMAGE=${packages_image}"
      --build-arg "PACKAGES_IMAGE_REF=${packages_image}"
    )
    if [[ -n ${ARCH_IMAGE:-} ]]; then
      base_build_args+=(--build-arg "ARCH_IMAGE=${ARCH_IMAGE}")
    fi
    podman build \
      --file "$containerfile" \
      --target base \
      --tag "$base_image" \
      --label "org.opencontainers.image.title=${base_name}" \
      --label "org.opencontainers.image.source=https://github.com/${GITHUB_REPOSITORY:-HuntedRaven7/Fristad}" \
      "${base_build_args[@]}" \
      "$context"
  fi
  build_args+=(
    --build-arg "BASE_IMAGE=${base_image}"
    --build-arg "BASE_IMAGE_REF=${base_image}"
  )
else
  # Building the base itself: BASE_VARIANT tells stage 00 whether to
  # add the [cachyos] repo (it matches *gaming*); matrix build_args
  # already pin it, this covers manual runs.
  build_args+=(--build-arg "BASE_VARIANT=${base_name}")
fi
emit base_image "$base_image"

echo "Building ${local_image} (target ${TARGET}) from ${containerfile} (context ${context}, common ${common_image:-none}, packages ${packages_image}, base ${base_image:-none})"
podman build \
  --file "$containerfile" \
  --target "$TARGET" \
  --tag "$local_image" \
  --label "org.opencontainers.image.title=${IMAGE}" \
  --label "org.opencontainers.image.source=https://github.com/${GITHUB_REPOSITORY:-HuntedRaven7/Fristad}" \
  --label "zip.tarxz.edward.fristad.variant=${VARIANT}" \
  --label "zip.tarxz.edward.fristad.channel=${CHANNEL}" \
  "${build_args[@]}" \
  "$context"

if [[ $TARGET == "base" ]]; then
  # Base is a substrate, not a laid-out bootc rootfs (no stage 20,
  # build trees and the [fristad] build repo still present — final
  # strips them), so container lint does not apply. Prove the
  # substrate payload is actually there instead.
  echo "Verifying bootc substrate in ${local_image}"
  podman run --rm "$local_image" bootc --version
else
  # bootc's own image lint: catches missing /sysroot, bad rootfs layout,
  # non-ostree-ready content, etc. Blocking on purpose (slice 1 gate);
  # if bootc is absent from the image this fails, which is the point.
  echo "Running bootc container lint on ${local_image}"
  podman run --rm "$local_image" bootc container lint
fi

emit built true
podman images "$local_image"

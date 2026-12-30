#!/bin/bash
# Promote bootc images testing -> stable by retagging the SAME digest.
#
# Settled policy (TUNAOS-DECISIONS.md): stable is gated on green
# criteria + a 7-day soak of the testing digest, with a manual release
# override. This script is the mechanics; bootc-promote.yml decides
# when it runs (daily soak check, or workflow_dispatch override).
#
# Env:
#   MODE          soak (scheduled check) | manual (dispatch override)
#   VARIANT       variant name, or "all"
#   REASON        required for manual mode; recorded in the audit issue
#   DRY_RUN       "true" to report the plan without retagging
#   PUBLISH       "true" only when vars.FRISTAD_BOOTC_PUBLISH == '1'
#   IMAGE_OWNER   GHCR owner (default: repository owner, lowercased)
#   SOAK_DAYS     soak length in days (default 7)
# Requires: skopeo, gh (GH_TOKEN), python3. Registry auth is done by
# the workflow (skopeo login) before this runs with PUBLISH=true.
#
# Behaviour while publishing is off / nothing is published yet: soak
# mode notices and exits 0 (a daily red X for "not launched yet" helps
# nobody); a manual non-dry-run fails loudly so an override is never a
# silent no-op.
set -euo pipefail

MODE=${MODE:-soak}
VARIANT=${VARIANT:-all}
REASON=${REASON:-}
DRY_RUN=${DRY_RUN:-false}
PUBLISH=${PUBLISH:-false}
SOAK_DAYS=${SOAK_DAYS:-7}
IMAGE_OWNER=${IMAGE_OWNER:-${GITHUB_REPOSITORY_OWNER:-huntedraven7}}
IMAGE_OWNER=${IMAGE_OWNER,,}

summary() {
  echo "$1"
  if [[ -n ${GITHUB_STEP_SUMMARY:-} ]]; then
    echo "$1" >>"$GITHUB_STEP_SUMMARY"
  fi
}

if [[ $MODE == "manual" && -z $REASON ]]; then
  echo "::error::Manual promotion requires a reason (inputs.reason)."
  exit 1
fi

if [[ $PUBLISH != "true" ]]; then
  msg="Publishing is gated off (vars.FRISTAD_BOOTC_PUBLISH != '1'); first publish is Edward's decision. Nothing to promote."
  if [[ $MODE == "manual" && $DRY_RUN != "true" ]]; then
    echo "::error::$msg"
    exit 1
  fi
  summary "::notice::$msg"
  exit 0
fi

# Green criteria are enforced per variant below via
# test/bootc/check-green.py against images/green-criteria.json:
# digest-bound evidence, fresh, skipped/missing is not green. The
# manual override may waive the soak only, never criteria
# (green-criteria.json policy.manual_override.may_never_waive).
# TODO(slice3/4): evidence production/storage is not wired yet;
# EVIDENCE_DIR (default images/evidence) is where per-variant
# <variant>-testing.json evidence files are expected to land.

# Variant list from the same source as the build matrix.
mapfile -t rows < <(python3 .github/scripts/bootc-matrix.py --names)
promoted=()
for row in "${rows[@]}"; do
  variant=${row%%$'\t'*}
  image=${row##*$'\t'}
  if [[ $VARIANT != "all" && $VARIANT != "$variant" ]]; then
    continue
  fi
  src="ghcr.io/${IMAGE_OWNER}/${image}:testing"
  dst="ghcr.io/${IMAGE_OWNER}/${image}:stable"

  if ! inspect=$(skopeo inspect "docker://${src}" 2>/dev/null); then
    msg="No testing image at ${src} yet; skipping ${variant}."
    if [[ $MODE == "manual" && $DRY_RUN != "true" ]]; then
      echo "::error::$msg"
      exit 1
    fi
    summary "::notice::$msg"
    continue
  fi
  digest=$(python3 -c 'import json,sys; print(json.load(sys.stdin)["Digest"])' <<<"$inspect")
  created=$(python3 -c 'import json,sys; print(json.load(sys.stdin).get("Created",""))' <<<"$inspect")

  # Green gate (both modes): evidence for this exact digest must
  # pass every criterion required for stable.
  evidence="${EVIDENCE_DIR:-images/evidence}/${variant}-testing.json"
  green=true
  if [[ -f $evidence ]]; then
    if ! python3 test/bootc/check-green.py --channel stable "$evidence"; then
      green=false
      summary "::warning::${variant}: green criteria not met for ${digest} (see check-green output above)."
    fi
  else
    green=false
    summary "::warning::${variant}: no evidence file at ${evidence}; missing evidence is not green."
  fi
  if [[ $green != "true" ]]; then
    if [[ $MODE == "manual" && $DRY_RUN != "true" ]]; then
      echo "::error::${variant}: manual override cannot waive green criteria."
      exit 1
    fi
    if [[ $DRY_RUN != "true" ]]; then
      continue
    fi
    summary "${variant}: dry run continues despite red green gate."
  fi

  # Soak: the testing digest itself must be at least SOAK_DAYS old.
  # Image Created time is the build time of that exact digest, so a
  # fresh testing push resets the clock, as intended.
  if [[ $MODE == "soak" ]]; then
    age_days=$(python3 - "$created" <<'EOF'
import sys
from datetime import datetime, timezone
try:
    created = datetime.fromisoformat(sys.argv[1].replace("Z", "+00:00"))
    print((datetime.now(timezone.utc) - created).days)
except Exception:
    print(-1)
EOF
)
    if (( age_days < SOAK_DAYS )); then
      summary "${variant}: testing digest ${digest} is ${age_days}d old (< ${SOAK_DAYS}d soak); not promoting."
      continue
    fi
    summary "${variant}: testing digest ${digest} soaked ${age_days}d; green criteria met."
  else
    summary "${variant}: MANUAL OVERRIDE by ${GITHUB_ACTOR:-unknown} — reason: ${REASON} (digest ${digest})"
  fi

  if [[ $DRY_RUN == "true" ]]; then
    summary "${variant}: dry run, would retag ${src} -> ${dst} at ${digest}."
    continue
  fi

  # Retag the same digest: skopeo copy of a tag copies the manifest
  # verbatim, so :stable and :testing resolve to one digest and the
  # cosign signature (keyed by digest) stays valid for both.
  skopeo copy "docker://${src}" "docker://${dst}"
  stable_digest=$(skopeo inspect --format '{{.Digest}}' "docker://${dst}")
  if [[ $stable_digest != "$digest" ]]; then
    echo "::error::${variant}: stable digest ${stable_digest} != testing digest ${digest} after retag."
    exit 1
  fi
  summary "${variant}: promoted ${dst} @ ${digest}."
  promoted+=("${variant} ${dst} @ ${digest}")
done

if (( ${#promoted[@]} > 0 )) && [[ $DRY_RUN != "true" ]]; then
  body=$(mktemp)
  {
    echo "Promotion mode: ${MODE}"
    if [[ $MODE == "manual" ]]; then
      echo "Manual override by @${GITHUB_ACTOR:-unknown}: ${REASON}"
    fi
    echo
    printf -- '- %s\n' "${promoted[@]}"
    echo
    echo "Run: ${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY}/actions/runs/${GITHUB_RUN_ID:-}"
  } >"$body"
  # Audit trail; failure to file must not undo a completed promotion.
  gh issue create --title "bootc promotion: testing -> stable ($(date -u +%F), ${MODE})" \
    --body-file "$body" --label promotion \
    || gh issue create --title "bootc promotion: testing -> stable ($(date -u +%F), ${MODE})" \
      --body-file "$body" \
    || echo "::warning::Promotion done but audit issue could not be filed."
fi

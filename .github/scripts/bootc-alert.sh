#!/bin/bash
# Deduplicated warn+issue helper: find the open issue with an exact
# title and comment on it, or create it. This is the local fallback for
# projectbluefin/actions find-alert-issue (see bootc-build.yml); it is
# also usable on its own. Requires gh with GH_TOKEN set.
#
# Usage: bootc-alert.sh <title> <body-file> [label]
set -euo pipefail

title=${1:?usage: bootc-alert.sh <title> <body-file> [label]}
body_file=${2:?usage: bootc-alert.sh <title> <body-file> [label]}
label=${3:-automation}

# Exact-title match among open issues; gh search is fuzzy, so filter.
existing=$(gh issue list --state open --limit 100 \
  --search "in:title ${title}" --json number,title \
  --jq ".[] | select(.title == \"${title//\"/\\\"}\") | .number" | head -n1)

if [[ -n $existing ]]; then
  echo "Updating existing alert issue #${existing}: ${title}"
  gh issue comment "$existing" --body-file "$body_file"
else
  echo "Creating alert issue: ${title}"
  # Label may not exist yet; do not fail the alert over it.
  gh issue create --title "$title" --body-file "$body_file" --label "$label" \
    || gh issue create --title "$title" --body-file "$body_file"
fi

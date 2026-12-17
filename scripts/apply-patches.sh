#!/bin/bash
# Apply the AOSP/LineageOS patches the dora build needs.
# The list lives in device/sony/tone-common/los22-local-patches/modified-projects.tsv
# (project path, base commit, patch file). Run from the top of the Android tree after `repo sync`.
set -euo pipefail
TOP=$(pwd)
B=device/sony/tone-common/los22-local-patches
[ -f "$B/modified-projects.tsv" ] || { echo "Run from the Android tree root after repo sync"; exit 1; }
while IFS=$'\t' read -r proj base patch; do
    [ -n "$proj" ] || continue
    head=$(git -C "$proj" rev-parse HEAD)
    if [ "$head" != "$base" ]; then
        echo "WARN $proj: HEAD $head differs from the patch base $base (pinned manifest not used?)"
    fi
    if git -C "$proj" apply --check -R "$TOP/$B/$patch" 2>/dev/null; then
        echo "skip  $proj (already applied)"
    else
        git -C "$proj" apply "$TOP/$B/$patch"
        echo "apply $proj"
    fi
done < "$B/modified-projects.tsv"

#!/usr/bin/env bash
# Personal fork: attach one build artifact to the release for this build
# number. The ios and macos jobs run at the same time, so either may create
# the release; the loser of that race just uploads.
set -euo pipefail
tag=$1 file=$2
repo=$GITHUB_REPOSITORY
gh release view "$tag" -R "$repo" >/dev/null 2>&1 ||
  gh release create "$tag" -R "$repo" --title "$tag" \
    --notes "iOS: unsigned IPA for LiveContainer. macOS: Apple Silicon, ad-hoc signed; first launch needs right-click > Open. Web image: \`ghcr.io/nina-17/readest:$tag\`. Commit $GITHUB_SHA." ||
  gh release view "$tag" -R "$repo" >/dev/null
gh release upload "$tag" "$file" --clobber -R "$repo"

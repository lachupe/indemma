#!/usr/bin/env bash
# Pushes the release builder images (tools/release/<platform>/Dockerfile, built by tools/release/native.sh) to GitHub's
# package registry as PRIVATE packages, so the release workflow (.github/workflows/release.yml) pulls them instead of
# compiling Qt Core for an hour on every run (FEAT.425, FEAT.426).
#
#   tools/release/push_builders.sh [--apply] [linux] [windows]
#
# Without --apply it only says what it would push. Needs `gh auth` with write:packages. An image not built yet is
# built first by native.sh's own rule (run native.sh once for that platform).
set -euo pipefail
cd "$(dirname "$0")/../.."
apply=0 platforms=()
for argument in "$@"; do
  case "$argument" in
    --apply) apply=1 ;;
    linux|windows) platforms+=("$argument") ;;
    *) echo "usage: tools/release/push_builders.sh [--apply] [linux] [windows]" >&2; exit 2 ;;
  esac
done
[[ ${#platforms[@]} -gt 0 ]] || platforms=(linux windows)
owner="lachupe"
for platform in "${platforms[@]}"; do
  image="indemma-$platform-builder:qt6.12.0"
  old_image="mume3d-$platform-builder:qt6.12.0"  # rename_repos: keep (built under the old name, as native.sh reads it)
  if ! docker image inspect "$image" > /dev/null 2>&1 && docker image inspect "$old_image" > /dev/null 2>&1; then
    docker tag "$old_image" "$image"
  fi
  if ! docker image inspect "$image" > /dev/null 2>&1; then
    echo "push_builders.sh: no image $image here: run tools/release/native.sh --platform=$platform once" >&2
    exit 1
  fi
  echo "push_builders.sh: $image -> ghcr.io/$owner/$image"
  [[ $apply == 1 ]] || continue
  gh auth token | docker login ghcr.io -u "$owner" --password-stdin > /dev/null
  docker tag "$image" "ghcr.io/$owner/$image"
  docker push "ghcr.io/$owner/$image"
done
[[ $apply == 1 ]] || echo "push_builders.sh: dry run; --apply pushes (private packages)"

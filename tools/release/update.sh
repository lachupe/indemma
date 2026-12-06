#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tools="$PWD"
usage="usage: tools/release/update.sh vX.Y.Z --base=vA.B.C [--from=<checkout>] [--platforms=linux,windows]"
version="" base="" from="$tools" platforms="linux,windows"
for argument in "$@"; do
  case "$argument" in
    --base=*) base="${argument#--base=}" ;;
    --from=*) from="$(cd "${argument#--from=}" && pwd)" ;;
    --platforms=*) platforms="${argument#--platforms=}" ;;
    v*) version="$argument" ;;
    *) echo "$usage" >&2; exit 2 ;;
  esac
done
[[ -n "$version" && -n "$base" ]] || { echo "$usage" >&2; exit 2; }
releases="$(python3 tools/store_paths.py storage)/releases"
base_dir="$releases/$base" out="$releases/$version"
[[ -f "$base_dir/manifest.json" ]] || { echo "update.sh: no base manifest at $base_dir/manifest.json" >&2; exit 2; }
git -C "$from" fetch -q origin "refs/tags/$version:refs/tags/$version" 2>/dev/null || true
tagged="$(git -C "$from" rev-parse -q --verify "refs/tags/$version^{commit}" || true)"
[[ -n "$tagged" ]] || { echo "update.sh: no tag $version: promote first (tools/release/promote.py)" >&2; exit 2; }
head="$(git -C "$from" rev-parse HEAD)"
[[ "$head" == "$tagged" ]] || { echo "update.sh: $from is at ${head:0:10}, $version is ${tagged:0:10}" >&2; exit 2; }
[[ -z "$(git -C "$from" status --porcelain --untracked-files=no)" ]] \
  || { echo "update.sh: $from has uncommitted changes" >&2; exit 2; }
mkdir -p "$out"
manifests=()
IFS=, read -r -a wanted <<< "$platforms"
previous=""
for platform in "${wanted[@]}"; do
  [[ -d "$base_dir/$platform" ]] || { echo "update.sh: the base has no $platform build" >&2; exit 2; }
  if [[ -f "$out/$platform/packs/manifest.json.sig" ]]; then
    echo "update.sh: $platform built already ($out/$platform)" >&2
  else
    rm -rf "${out:?}/$platform"
    echo "update.sh: building $platform (log $out/$platform.build.log)" >&2
    "$from/tools/release/build.sh" --platform="$platform" "$out/$platform" --previous="${previous:-$base_dir/$platform}" \
      > "$out/$platform.build.log" 2>&1 || { tail -20 "$out/$platform.build.log" >&2; exit 1; }
  fi
  manifests+=("$out/$platform/packs/manifest.json")
  previous="${previous:-$out/$platform}"
done
python3 tools/release/merge.py --out "$out/manifest.json" --release "${version#v}" "${manifests[@]}"
python3 tools/release/sign.py sign "$out/manifest.json" >&2
rm -rf "${out:?}/chunks" "${out:?}/delta"
mkdir "$out/chunks"
for platform in "${wanted[@]}"; do
  cp -aln "$out/$platform/chunks/." "$out/chunks/"
done
base_release="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["release"])' "$base_dir/manifest.json")"
python3 tools/release/delta.py --base "$base_dir/manifest.json" --new "$out/manifest.json" --chunks "$out/chunks" \
  --out "$out/delta" --expect-base "$base_release"
python3 tools/release/publish.py "$out/delta"
echo "update.sh: $version ready in $out/delta; upload after the user's go: python3 tools/release/publish.py $out/delta --apply" >&2

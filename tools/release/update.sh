#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tools="$PWD"
usage="usage: tools/release/update.sh vX.Y.Z --base=vA.B.C [--from=<checkout>] [--platforms=linux,windows,macos] [--refresh-held=<manifest>|base] [--held-chunks=<dir>]"
version="" base="" from="$tools" platforms="linux,windows,macos" held=()
for argument in "$@"; do
  case "$argument" in
    --base=*) base="${argument#--base=}" ;;
    --from=*) from="$(cd "${argument#--from=}" && pwd)" ;;
    --platforms=*) platforms="${argument#--platforms=}" ;;
    --refresh-held=*) held+=(--refresh-held "${argument#--refresh-held=}") ;;
    --held-chunks=*) held+=(--held-chunks "${argument#--held-chunks=}") ;;
    v*) version="$argument" ;;
    *) echo "$usage" >&2; exit 2 ;;
  esac
done
[[ -n "$version" && -n "$base" ]] || { echo "$usage" >&2; exit 2; }
releases="$(python3 tools/store_paths.py storage)/releases"
base_dir="$releases/$base" out="$releases/$version"
git -C "$from" fetch -q origin "refs/tags/$version:refs/tags/$version" 2>/dev/null || true
tagged="$(git -C "$from" rev-parse -q --verify "refs/tags/$version^{commit}" || true)"
[[ -n "$tagged" ]] || { echo "update.sh: no tag $version: promote first (tools/release/promote.py)" >&2; exit 2; }
head="$(git -C "$from" rev-parse HEAD)"
[[ "$head" == "$tagged" ]] || { echo "update.sh: $from is at ${head:0:10}, $version is ${tagged:0:10}" >&2; exit 2; }
[[ -z "$(git -C "$from" status --porcelain --untracked-files=no)" ]] \
  || { echo "update.sh: $from has uncommitted changes" >&2; exit 2; }
[[ -f "$base_dir/packs/manifest.json" ]] || { echo "update.sh: no build at $base_dir (packs/manifest.json)" >&2; exit 2; }
if [[ -f "$out/packs/manifest.json.sig" ]]; then
  echo "update.sh: built already ($out)" >&2
else
  mkdir -p "$(dirname "$out")"
  echo "update.sh: building $platforms (log $out.build.log)" >&2
  "$from/tools/release/build.sh" "$out" --platforms="$platforms" --previous="$base_dir" --release="${version#v}" \
    > "$out.build.log" 2>&1 || { tail -20 "$out.build.log" >&2; exit 1; }
fi
rm -rf "${out:?}/delta"
base_release="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["release"])' "$base_dir/packs/manifest.json")"
python3 tools/release/delta.py --base "$base_dir/packs/manifest.json" --new "$out/packs/manifest.json" --chunks "$out/chunks" \
  --out "$out/delta" --expect-base "$base_release" --platforms "$platforms" "${held[@]}"
python3 tools/release/publish.py "$out/delta"
echo "update.sh: $version ready in $out/delta; upload after the user's go: python3 tools/release/publish.py $out/delta --apply" >&2

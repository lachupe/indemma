#!/usr/bin/env bash
# Fetches OpenMoji (https://openmoji.org, CC BY-SA 4.0) for the social icons: the release zip of
# every glyph as a black-line 618x618 PNG, the glyph table openmoji.json and the licence, into
# assets/packs/openmoji/ beside the checkout (outside git, beside the other packs). Only the built discs
# in assets/ui/socials/_default/ are committed; tools/build_social_icons.py makes them from here.
#
# Usage:  tools/fetch_openmoji.sh [version] [destination]
#
# Verifies the download against the size GitHub's release API reports, tests the zip, unpacks it
# and writes SHA256SUMS and FETCHED.txt (urls, date, size) beside it. Rerunning with the same
# version skips the download when the zip on disk already has the release's size.
set -euo pipefail
version="${1:-17.0.0}"
dest="${2:-$(python3 "$(dirname "$0")/store_paths.py" beside)/assets/packs/openmoji}"
repo="hfg-gmuend/openmoji"
asset="openmoji-618x618-black.zip"
base="https://github.com/$repo/releases/download/$version"
raw="https://raw.githubusercontent.com/$repo/$version"
mkdir -p "$dest"
cd "$dest"

expected=$(curl -fsSL "https://api.github.com/repos/$repo/releases/tags/$version" \
  | python3 -c "import json,sys; d=json.load(sys.stdin); print(next((a['size'] for a in d['assets'] if a['name']=='$asset'), ''))")
if [[ -z "$expected" ]]; then
  echo "Release $version has no $asset." >&2
  exit 1
fi
have=$(stat -c %s "$asset" 2>/dev/null || echo 0)
if [[ "$have" != "$expected" ]]; then
  echo "Downloading $base/$asset ($expected bytes)"
  curl -fL --retry 3 -o "$asset.part" "$base/$asset"
  mv "$asset.part" "$asset"
fi
have=$(stat -c %s "$asset")
if [[ "$have" != "$expected" ]]; then
  echo "$asset is $have bytes, the release says $expected." >&2
  exit 1
fi
python3 -c "import zipfile,sys; z=zipfile.ZipFile('$asset'); bad=z.testzip(); sys.exit('corrupt member: '+bad if bad else 0)"

curl -fsSL -o openmoji.json "$raw/data/openmoji.json"
curl -fsSL -o LICENSE.txt "$raw/LICENSE.txt"
python3 -c "import json; d=json.load(open('openmoji.json')); assert isinstance(d, list) and len(d) > 1000, 'openmoji.json looks wrong'"
grep -qi "creative commons\|CC BY-SA\|Attribution-ShareAlike" LICENSE.txt || { echo "LICENSE.txt does not look like the licence." >&2; exit 1; }

rm -rf 618x618-black
mkdir -p 618x618-black
python3 -c "import zipfile; zipfile.ZipFile('$asset').extractall('618x618-black')"
count=$(find 618x618-black -name '*.png' | wc -l)
if (( count < 3000 )); then
  echo "Only $count PNGs unpacked." >&2
  exit 1
fi
sha256sum "$asset" openmoji.json LICENSE.txt > SHA256SUMS
cat > FETCHED.txt <<INFO
OpenMoji $version, fetched $(date -u +%Y-%m-%dT%H:%M:%SZ) by Indemma tools/fetch_openmoji.sh
$base/$asset ($expected bytes, $count PNGs in 618x618-black/)
$raw/data/openmoji.json
$raw/LICENSE.txt
Licence: CC BY-SA 4.0. Attribution: "All emojis designed by OpenMoji - the open-source emoji and
icon project. License: CC BY-SA 4.0"
INFO
echo "OpenMoji $version: $count glyphs in $dest/618x618-black"

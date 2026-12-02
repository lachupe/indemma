#!/usr/bin/env python3
"""Merges the platforms' release manifests into the one manifest a base release publishes (FEAT.424 slice 3).

    python3 tools/release/merge.py --out MERGED.json LINUX/packs/manifest.json WINDOWS/packs/manifest.json [--release NAME]

Each platform's build (tools/release/build.sh) writes its own manifest; the base release on GitHub Releases holds one
`manifest.json` for every platform (FEAT.425: one engine per system). The merged manifest keeps each platform's engine
as its `engine-<platform>` entry (an older "engine" entry is named after its manifest's platform) and every other pack
once: a pack must be the same (version, size, sha256) in every input, else nothing is written. No two files may share
one flat name with different bytes (sources are flat). Its `platform` is "" (all); its release is the first input's
unless --release names one. Its serial (signed with it: launchers refuse a lower serial than the newest they installed)
is the highest input's unless --serial names one; its kind is "base". Sign it afterwards (tools/release/sign.py sign MERGED.json).
"""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import packer  # noqa: E402

SAME = ("version", "bytes", "sha256", "chunks")  # chunks: compress.py's, the same when the bytes are


def merge(manifests, release=None, serial=None):
    """The merged manifest of `manifests` (dicts); SystemExit naming what does not fit."""
    if not manifests:
        raise SystemExit("merge.py: no manifests")
    packs, order, engines = {}, [], []
    for manifest in manifests:
        platform = manifest.get("platform", "")
        for entry in manifest.get("packs", []):
            name = entry["name"]
            if packer.is_engine(name):
                if name == packer.ENGINE:
                    if not platform:
                        raise SystemExit("merge.py: an engine entry without a platform")
                    entry = dict(entry, name=packer.engine_name(platform))
                if any(e["name"] == entry["name"] for e in engines):
                    raise SystemExit(f"merge.py: two manifests carry {entry['name']}")
                engines.append(entry)
                continue
            if name in packs:
                differs = [k for k in SAME if packs[name].get(k) != entry.get(k)]
                if differs:
                    raise SystemExit(f"merge.py: pack {name} differs between the platforms' builds ({', '.join(differs)})")
                continue
            packs[name] = entry
            order.append(name)
    entries = engines + [packs[name] for name in order]
    clashes = packer.flat_clashes(entries)
    if clashes:
        raise SystemExit(f"merge.py: files of one flat name with different bytes: {', '.join(clashes)}")
    if serial is None:
        serial = max(int(m.get("serial", 0)) for m in manifests)
    if serial <= 0:
        raise SystemExit("merge.py: no serial (the platforms' manifests predate it; give --serial)")
    return {"schema": manifests[0].get("schema", 1), "release": release or manifests[0]["release"], "kind": "base",
            "serial": serial, "platform": "", "packs": entries}


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("manifests", nargs="+")
    parser.add_argument("--out", required=True)
    parser.add_argument("--release")
    parser.add_argument("--serial", type=int)
    args = parser.parse_args(argv)
    loaded = []
    for path in args.manifests:
        with open(path) as handle:
            loaded.append(json.load(handle))
    merged = merge(loaded, args.release, args.serial)
    with open(args.out, "w") as handle:
        json.dump(merged, handle, indent="\t")
        handle.write("\n")
    print(f"merge.py: {args.out}: release {merged['release']}, engines "
          f"{', '.join(e['name'] for e in merged['packs'] if packer.is_engine(e['name']))}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

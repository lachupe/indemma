#!/usr/bin/env python3
"""Makes the release's delta against its base: a signed delta manifest and the chunk files to upload (FEAT.424, ADR 0193).

    python3 tools/release/delta.py --base BASE_MANIFEST --new NEW_MANIFEST --chunks NEW_CHUNKS_DIR --out DELTA_DIR
        [--key PATH] [--share 0.5] [--budget-gb 5] [--over-budget] [--expect-base RELEASE]

The base is the release on GitHub Releases (its merged manifest, kind "base"); the new release is the merged manifest of
a build made with --previous=<the base's build>, so an unchanged pack keeps the base's version and bytes, and compressed
(tools/release/compress.py): every file carries its zstd `chunks`. The delta holds the new release's entries whose
version differs from the base's (a new pack, a changed one, the launcher when it changed), cumulative against the base
and never a chain (the user, 2026-11-30: "r2 cloudflare stores only one set of deltas vs base image. No chains. Old
gone, new uploaded."). DELTA_DIR then holds manifest.json (kind "delta", `base` the base's release, the new release's
name and serial), its signature manifest.json.sig, every chunk the delta names (hard links of NEW_CHUNKS_DIR's, each
checked against its size and sha256), and upload.txt (one chunk file name a line): the folder IS what goes under
delta/ in the bucket (tools/release/publish.py).

Refused (nothing written):
- the base is not of kind "base", or the new release is not newer (its serial at or below the base's), or --expect-base
  names another base release;
- an entry whose version is the base's but whose bytes differ: the new release was not built with --previous=<this
  base> (a base mismatch);
- an engine entry for a platform the base lacks (a launcher on that platform has no base to lay it over);
- a pack the base has and the new release drops (a delta only adds or replaces entries; make a new base);
- a file without its chunks, or a chunk missing or not matching in NEW_CHUNKS_DIR;
- a delta over the budget (--budget-gb, 5 GB: the user's share of the free 10 GB) unless --over-budget.
Said, not refused: a delta over --share of the base's download ("Worst case - delta equals pack", the user, 2026-11-30).
"""
import argparse
import json
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compress  # noqa: E402
import packer  # noqa: E402
import sign  # noqa: E402

SHARE = 0.5
BUDGET_GB = 5.0
UPLOAD_LIST = "upload.txt"
MANIFEST = "manifest.json"


class Refused(SystemExit):
    pass


def download_bytes(entries):
    return sum(c["bytes"] for entry in entries for item in (entry.get("parts") or [entry]) for c in item.get("chunks", []))


def chunks_of(entries):
    return [c for entry in entries for item in (entry.get("parts") or [entry]) for c in item.get("chunks", [])]


def plan(base, new, expect_base=None):
    """The delta manifest of `new` against `base` (dicts), or Refused naming why."""
    problems = []
    if base.get("kind", "base") != "base":
        problems.append(f"the base manifest is of kind {base.get('kind')}")
    if expect_base and base.get("release") != expect_base:
        problems.append(f"the base manifest is release {base.get('release')}, not {expect_base}")
    if int(new.get("serial", 0)) <= int(base.get("serial", 0)):
        problems.append(f"the new release's serial {new.get('serial')} is not above the base's {base.get('serial')}")
    if new.get("release") == base.get("release"):
        problems.append(f"the new release has the base's name {base.get('release')}")
    old = {entry["name"]: entry for entry in base.get("packs", [])}
    names = {entry["name"] for entry in new.get("packs", [])}
    changed = []
    for entry in new.get("packs", []):
        before = old.get(entry["name"])
        if before is None and packer.is_engine(entry["name"]):
            problems.append(f"{entry['name']}: an engine for a platform the base {base.get('release')} lacks")
            continue
        if before is not None and before.get("version") == entry.get("version"):
            if before.get("sha256") != entry.get("sha256") or before.get("bytes") != entry.get("bytes"):
                problems.append(f"{entry['name']} {entry['version']}: the base's version with other bytes; the new "
                                f"release was not built with --previous=<the base {base.get('release')}>")
            continue
        for item in entry.get("parts") or [entry]:
            if not item.get("chunks"):
                problems.append(f"{entry['name']}: {item['file']} has no chunks (run tools/release/compress.py)")
        changed.append(entry)
    for name in old:
        if name not in names:
            problems.append(f"{name}: the base has it, the new release drops it; a delta cannot remove a pack "
                            f"(make a new base)")
    if problems:
        raise Refused("delta.py: refused:\n  " + "\n  ".join(problems))
    clashes = packer.flat_clashes(changed)
    if clashes:
        raise Refused(f"delta.py: refused: files of one flat name with different bytes: {', '.join(clashes)}")
    made = {"schema": new.get("schema", 1), "release": new["release"], "kind": "delta", "base": base["release"],
            "serial": int(new["serial"]), "platform": new.get("platform", ""), "packs": changed}
    if new.get("notes"):
        made["notes"] = new["notes"]
    return made


def sha256_file(path):
    return compress.sha256_file(path)


def make(base_path, new_path, chunks_dir, out, key=None, pem=None, share=SHARE, budget_gb=BUDGET_GB,
         over_budget=False, expect_base=None, sign_it=True, say=print):
    """Writes DELTA_DIR; returns the delta manifest."""
    with open(base_path) as handle:
        base = json.load(handle)
    with open(new_path) as handle:
        new = json.load(handle)
    delta = plan(base, new, expect_base)
    chunks = chunks_of(delta["packs"])
    size = download_bytes(delta["packs"])
    if size > budget_gb * 1e9 and not over_budget:
        raise Refused(f"delta.py: refused: the delta is {size / 1e9:.2f} GB, over the {budget_gb:g} GB budget "
                      f"(--over-budget to go on; the free tier is 10 GB with the screenshots)")
    whole = download_bytes(base.get("packs", []))
    if whole and size > share * whole:
        say(f"delta.py: note: the delta is {100 * size / whole:.0f} % of the base's download ({size / 1e6:.1f} of "
            f"{whole / 1e6:.1f} MB); worst case a delta equals the packs, but a new base may be due")
    missing = []
    for chunk in chunks:
        path = os.path.join(chunks_dir, chunk["file"])
        if not os.path.isfile(path) or os.path.getsize(path) != chunk["bytes"] or sha256_file(path) != chunk["sha256"]:
            missing.append(chunk["file"])
    if missing:
        raise Refused(f"delta.py: refused: {len(missing)} chunks missing or not matching in {chunks_dir}, e.g. "
                      f"{', '.join(missing[:3])}")
    if os.path.exists(out) and os.listdir(out):
        raise Refused(f"delta.py: {out} is not empty; name a new folder")
    os.makedirs(out, exist_ok=True)
    for chunk in chunks:
        source, target = os.path.join(chunks_dir, chunk["file"]), os.path.join(out, chunk["file"])
        if os.path.exists(target):
            continue  # the same flat name and sum twice (flat_clashes allows it)
        try:
            os.link(source, target)
        except OSError:
            shutil.copyfile(source, target)
    manifest = os.path.join(out, MANIFEST)
    with open(manifest, "w") as handle:
        json.dump(delta, handle, indent="\t")
        handle.write("\n")
    with open(os.path.join(out, UPLOAD_LIST), "w") as handle:
        handle.write("".join(sorted({c["file"] + "\n" for c in chunks})))
    if sign_it:
        sign.sign(manifest, key or sign.default_key(), pem)
    say(f"delta.py: {out}: release {delta['release']} over base {delta['base']}, {len(delta['packs'])} entries "
        f"({', '.join(e['name'] for e in delta['packs']) or 'none'}), {len(chunks)} chunks, {size / 1e6:.1f} MB")
    return delta


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--base", required=True, help="the base release's merged manifest")
    parser.add_argument("--new", required=True, help="the new release's merged, compressed manifest")
    parser.add_argument("--chunks", required=True, help="the folder of the new release's chunk files")
    parser.add_argument("--out", required=True)
    parser.add_argument("--key")
    parser.add_argument("--share", type=float, default=SHARE)
    parser.add_argument("--budget-gb", type=float, default=BUDGET_GB)
    parser.add_argument("--over-budget", action="store_true")
    parser.add_argument("--expect-base")
    args = parser.parse_args(argv)
    try:
        make(args.base, args.new, args.chunks, args.out, args.key, None, args.share, args.budget_gb, args.over_budget,
             args.expect_base, say=lambda line: print(line, file=sys.stderr))
    except Refused as refused:
        print(refused.code, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

#!/usr/bin/env python3
"""Makes the release's delta against its base: signed delta manifests and the chunk files to upload (FEAT.424, ADR 0193,
ADR 0537).

    python3 tools/release/delta.py --base BASE_MANIFEST --new NEW_MANIFEST --chunks NEW_CHUNKS_DIR --out DELTA_DIR
        [--platforms linux,windows] [--refresh-held HELD_DELTA_MANIFEST|base] [--held-chunks HELD_CHUNKS_DIR]
        [--key PATH] [--share 0.5] [--budget-gb 5] [--over-budget] [--expect-base RELEASE]

The base is the release on GitHub Releases (its merged manifest, kind "base"); the new release is the merged manifest of
a build made with --previous=<the base's build>, so an unchanged pack keeps the base's version and bytes, and compressed
(tools/release/compress.py): every file carries its zstd `chunks`. The delta holds the new release's entries whose
version differs from the base's (a new pack, a changed one, the launcher when it changed), cumulative against the base
and never a chain (the user, 2026-11-30: "r2 cloudflare stores only one set of deltas vs base image. No chains. Old
gone, new uploaded.").

Each platform reads its own delta (ADR 0537): DELTA_DIR holds manifest-<platform>.json (kind "delta", `base` the base's
release, the new release's name and serial, `platforms` the platforms it serves, `base_platforms` the base's) for every
platform named by --platforms (short names linux, windows, macos or the full platform strings; default every platform
of the base), each with its signature. When every platform of the base is named, manifest.json is the same bytes: the
delta launchers from before ADR 0537 read on every platform. A partial release writes no manifest.json, unless
--refresh-held names the content the held platforms stand on now (the published legacy delta manifest, or "base" when
none is published): then manifest.json and each held platform's manifest are the launcher refresh, that content with only
the launcher entry replaced by the new release's, under the held content's release name and notes and the new serial,
for every platform (`launcher_refresh` true). --held-chunks is the folder of the held delta's chunk files. DELTA_DIR also holds every chunk the
manifests name (hard links, each checked against its size and sha256), upload.txt (one chunk file name a line) and
manifests.txt (one manifest name a line): the folder IS what goes under delta/ in the bucket (tools/release/publish.py).

Refused (nothing written):
- the base is not of kind "base", or the new release is not newer (its serial at or below the base's), or --expect-base
  names another base release;
- an entry whose version is the base's but whose bytes differ: the new release was not built with --previous=<this
  base> (a base mismatch);
- an engine entry for a platform the base lacks (a launcher on that platform has no base to lay it over);
- a named platform the base lacks, or whose engine the new release lacks;
- a pack the base has and the new release drops (a delta only adds or replaces entries; make a new base); an engine of a
  platform not named is not a drop;
- --refresh-held when every platform is named, a held delta for another base, a new release without a launcher or
  with the base's launcher, a launcher exported with another Godot than an engine it would run on, a held delta that
  names chunks without --held-chunks;
- a file without its chunks, or a chunk missing or not matching in NEW_CHUNKS_DIR (or HELD_CHUNKS_DIR);
- a delta over the budget (--budget-gb, 5 GB: the user's share of the free 10 GB) unless --over-budget.
Said, not refused: a delta over --share of the base's download ("Worst case - delta equals pack", the user, 2026-11-30).
"""
import argparse
import json
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import packer  # noqa: E402
import sign  # noqa: E402

SHARE = 0.5
BUDGET_GB = 5.0
UPLOAD_LIST = "upload.txt"
MANIFEST_LIST = "manifests.txt"
MANIFEST = "manifest.json"
BASE = "base"


class Refused(SystemExit):
    pass


def download_bytes(entries):
    return sum(c["bytes"] for entry in entries for item in (entry.get("parts") or [entry]) for c in item.get("chunks", []))


def chunks_of(entries):
    return [c for entry in entries for item in (entry.get("parts") or [entry]) for c in item.get("chunks", [])]


def platform_manifest(platform):
    """The name of the delta manifest a launcher on `platform` reads."""
    return f"manifest-{platform}.json"


def platforms_of(manifest):
    """The platforms of the manifest's engines, sorted."""
    return sorted(entry["name"][len(packer.ENGINE) + 1:] for entry in manifest.get("packs", [])
                  if entry["name"].startswith(packer.ENGINE + "-"))


def named_platforms(base, wanted):
    """The base's platforms `wanted` names (short names or full platform strings), sorted; every one for None."""
    known = platforms_of(base)
    if wanted is None:
        return known
    chosen, problems = set(), []
    for word in wanted:
        match = [p for p in known if p == word or p.startswith(word + ".")]
        if len(match) != 1:
            problems.append(f"the platform {word} is not one of the base's ({', '.join(known) or 'none'})")
        else:
            chosen.add(match[0])
    if problems or not chosen:
        raise Refused("delta.py: refused:\n  " + "\n  ".join(problems or ["no platform named"]))
    return sorted(chosen)


def plan(base, new, expect_base=None, platforms=None):
    """The delta manifest of `new` against `base` (dicts) for `platforms` (None: every platform of the base), or Refused
    naming why."""
    problems = []
    if base.get("kind", "base") != "base":
        problems.append(f"the base manifest is of kind {base.get('kind')}")
    if expect_base and base.get("release") != expect_base:
        problems.append(f"the base manifest is release {base.get('release')}, not {expect_base}")
    if int(new.get("serial", 0)) <= int(base.get("serial", 0)):
        problems.append(f"the new release's serial {new.get('serial')} is not above the base's {base.get('serial')}")
    if new.get("release") == base.get("release"):
        problems.append(f"the new release has the base's name {base.get('release')}")
    served = named_platforms(base, platforms)
    held = {packer.engine_name(p) for p in platforms_of(base) if p not in served}
    old = {entry["name"]: entry for entry in base.get("packs", [])}
    names = {entry["name"] for entry in new.get("packs", [])}
    for platform in served:
        if packer.engine_name(platform) not in names:
            problems.append(f"{packer.engine_name(platform)}: the new release has no engine for {platform}")
    changed = []
    for entry in new.get("packs", []):
        before = old.get(entry["name"])
        if before is None and packer.is_engine(entry["name"]):
            problems.append(f"{entry['name']}: an engine for a platform the base {base.get('release')} lacks")
            continue
        if entry["name"] in held:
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
        if name not in names and name not in held:
            problems.append(f"{name}: the base has it, the new release drops it; a delta cannot remove a pack "
                            f"(make a new base)")
    if problems:
        raise Refused("delta.py: refused:\n  " + "\n  ".join(problems))
    clashes = packer.flat_clashes(changed)
    if clashes:
        raise Refused(f"delta.py: refused: files of one flat name with different bytes: {', '.join(clashes)}")
    made = {"schema": new.get("schema", 1), "release": new["release"], "kind": "delta", "base": base["release"],
            "serial": int(new["serial"]), "platform": new.get("platform", ""), "platforms": served,
            "base_platforms": platforms_of(base), "packs": changed}
    if new.get("notes"):
        made["notes"] = new["notes"]
    return made


def refresh(base, held, new):
    """The launcher refresh for the platforms a partial release holds (ADR 0537): `held` (the delta manifest they stand
    on, or None for the base alone) with only the launcher entry replaced by `new`'s, under the new serial, for every
    platform of the base; or Refused naming why."""
    problems = []
    if held is not None and (held.get("kind") != "delta" or held.get("base") != base.get("release")):
        problems.append(f"the held delta {held.get('release')} (kind {held.get('kind')}) is not a delta over the base "
                        f"{base.get('release')}")
    launcher = next((e for e in new.get("packs", []) if e["name"] == packer.LAUNCHER), None)
    if launcher is None:
        problems.append(f"the new release {new.get('release')} has no {packer.LAUNCHER} entry")
    if held is not None and int(held.get("serial", 0)) >= int(new.get("serial", 0)):
        problems.append(f"the held delta's serial {held.get('serial')} is not below the new release's {new.get('serial')}")
    before = next((e for e in base.get("packs", []) if e["name"] == packer.LAUNCHER), None)
    if launcher is not None and before is not None and before.get("version") == launcher.get("version"):
        problems.append(f"the new release's {packer.LAUNCHER} is the base's ({launcher.get('version')}): a refresh "
                        f"would bring launchers nothing; publish a delta for every platform first")
    held_entries = {e["name"]: e for e in (held or {}).get("packs", [])}
    for platform in platforms_of(base):
        name = packer.engine_name(platform)
        engine = held_entries.get(name) or next(e for e in base["packs"] if e["name"] == name)
        if launcher is not None and (not engine.get("godot") or engine.get("godot") != launcher.get("godot")):
            problems.append(f"{name} {engine.get('version')} runs Godot {engine.get('godot') or '(not said)'}, the "
                            f"new {packer.LAUNCHER} was exported with {launcher.get('godot') or '(not said)'}: the "
                            f"refresh would not start on {platform}")
    if launcher is not None:
        for item in launcher.get("parts") or [launcher]:
            if not item.get("chunks"):
                problems.append(f"{packer.LAUNCHER}: {item['file']} has no chunks (run tools/release/compress.py)")
    if problems:
        raise Refused("delta.py: refused:\n  " + "\n  ".join(problems))
    entries = [e for e in held_entries.values() if e["name"] != packer.LAUNCHER] + [launcher]
    content = held or base
    made = {"schema": new.get("schema", 1), "release": content["release"], "kind": "delta", "base": base["release"],
            "serial": int(new["serial"]), "platform": new.get("platform", ""), "platforms": platforms_of(base),
            "base_platforms": platforms_of(base), "launcher_refresh": True, "packs": entries}
    if content.get("notes"):
        made["notes"] = content["notes"]
    return made


def checked_chunks(chunks, folder):
    """The chunk file names of `chunks` missing in `folder` or not matching their size and sha256."""
    missing = []
    for chunk in chunks:
        path = os.path.join(folder, chunk["file"]) if folder else ""
        if not path or not os.path.isfile(path) or os.path.getsize(path) != chunk["bytes"] or \
                packer.sha256_of(path) != chunk["sha256"]:
            missing.append(chunk["file"])
    return missing


def write_manifest(path, manifest):
    with open(path, "w") as handle:
        json.dump(manifest, handle, indent="\t")
        handle.write("\n")


def make(base_path, new_path, chunks_dir, out, key=None, pem=None, share=SHARE, budget_gb=BUDGET_GB,
         over_budget=False, expect_base=None, sign_it=True, say=print, platforms=None, refresh_held=None,
         held_chunks=None):
    """Writes DELTA_DIR; returns the delta manifest of the named platforms."""
    with open(base_path) as handle:
        base = json.load(handle)
    with open(new_path) as handle:
        new = json.load(handle)
    delta = plan(base, new, expect_base, platforms)
    every = platforms_of(base)
    held_platforms = [p for p in every if p not in delta["platforms"]]
    manifests = {platform_manifest(p): delta for p in delta["platforms"]}
    sources = {c["file"]: chunks_dir for c in chunks_of(delta["packs"])}
    if refresh_held is not None:
        if not held_platforms:
            raise Refused("delta.py: refused: --refresh-held with every platform of the base named; a full release "
                          "writes manifest.json itself")
        held = None
        if refresh_held != BASE:
            with open(refresh_held) as handle:
                held = json.load(handle)
        fresh = refresh(base, held, new)
        held_names = {c["file"] for c in chunks_of(held["packs"])} if held else set()
        if held_names and not held_chunks:
            raise Refused("delta.py: refused: the held delta names chunks: --held-chunks names the folder of its build's "
                          "chunk files")
        for chunk in chunks_of(fresh["packs"]):
            sources.setdefault(chunk["file"], held_chunks if chunk["file"] in held_names else chunks_dir)
        manifests[MANIFEST] = fresh
        for p in held_platforms:
            manifests[platform_manifest(p)] = fresh
    elif not held_platforms:
        manifests[MANIFEST] = delta
    chunks = {c["file"]: c for m in manifests.values() for c in chunks_of(m["packs"])}
    size = sum(c["bytes"] for c in chunks.values())
    if size > budget_gb * 1e9 and not over_budget:
        raise Refused(f"delta.py: refused: the delta is {size / 1e9:.2f} GB, over the {budget_gb:g} GB budget "
                      f"(--over-budget to go on; the free tier is 10 GB with the screenshots)")
    whole = download_bytes(base.get("packs", []))
    if whole and size > share * whole:
        say(f"delta.py: note: the delta is {100 * size / whole:.0f} % of the base's download ({size / 1e6:.1f} of "
            f"{whole / 1e6:.1f} MB); worst case a delta equals the packs, but a new base may be due")
    missing = [name for name, chunk in chunks.items() if checked_chunks([chunk], sources[name])]
    if missing:
        raise Refused(f"delta.py: refused: {len(missing)} chunks missing or not matching in "
                      f"{' or '.join(sorted({str(sources[n]) for n in missing}))}, e.g. {', '.join(missing[:3])}")
    if os.path.exists(out) and os.listdir(out):
        raise Refused(f"delta.py: {out} is not empty; name a new folder")
    os.makedirs(out, exist_ok=True)
    for name in chunks:
        source, target = os.path.join(sources[name], name), os.path.join(out, name)
        try:
            os.link(source, target)
        except OSError:
            shutil.copyfile(source, target)
    signed = {}
    for name in sorted(manifests, key=lambda n: (n == MANIFEST, n)):
        path = os.path.join(out, name)
        made = manifests[name]
        write_manifest(path, made)
        if not sign_it:
            continue
        twin = signed.get(id(made))
        if twin:
            shutil.copyfile(twin + sign.SUFFIX, path + sign.SUFFIX)
        else:
            sign.sign(path, key or sign.default_key(), pem)
            signed[id(made)] = path
    with open(os.path.join(out, UPLOAD_LIST), "w") as handle:
        handle.write("".join(name + "\n" for name in sorted(chunks)))
    with open(os.path.join(out, MANIFEST_LIST), "w") as handle:
        handle.write("".join(name + "\n" for name in sorted(manifests)))
    say(f"delta.py: {out}: release {delta['release']} over base {delta['base']} for {', '.join(delta['platforms'])}, "
        f"{len(delta['packs'])} entries ({', '.join(e['name'] for e in delta['packs']) or 'none'}), {len(chunks)} "
        f"chunks, {size / 1e6:.1f} MB; manifests {', '.join(sorted(manifests))}")
    if refresh_held is not None:
        say(f"delta.py: {', '.join(held_platforms)} and launchers from before ADR 0537 get the launcher refresh: "
            f"release {manifests[MANIFEST]['release']}, {len(manifests[MANIFEST]['packs'])} entries")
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
    parser.add_argument("--platforms", help="the platforms this release serves (linux,windows,macos); default all")
    parser.add_argument("--refresh-held", help="the held platforms' published delta manifest, or 'base'")
    parser.add_argument("--held-chunks", help="the folder of the held delta's chunk files")
    args = parser.parse_args(argv)
    wanted = [w.strip() for w in args.platforms.split(",") if w.strip()] if args.platforms else None
    try:
        make(args.base, args.new, args.chunks, args.out, args.key, None, args.share, args.budget_gb, args.over_budget,
             args.expect_base, say=lambda line: print(line, file=sys.stderr), platforms=wanted,
             refresh_held=args.refresh_held, held_chunks=args.held_chunks)
    except Refused as refused:
        print(refused.code, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

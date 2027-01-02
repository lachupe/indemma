#!/usr/bin/env python3
"""Makes the release's delta against its base: signed manifest-<platform>.json files and the chunks they name (ADR 0572).

    python3 tools/release/delta.py --base BASE/packs/manifest.json --new NEW/packs/manifest.json --chunks NEW/chunks
        --out DELTA_DIR [--platforms linux,windows] [--key PATH] [--share 0.5] [--expect-base RELEASE] [--jobs N]

Both builds stand whole beside their manifests: a changed pack's entry also names, in `patch`, its unpacking
instructions against the base's pack (tools/release/patch.py, ADR 0221).
"""
import argparse
import json
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compress  # noqa: E402
import packer  # noqa: E402
import patch  # noqa: E402
import sign  # noqa: E402

SHARE = 0.5
TAG = "delta"
UPLOAD_LIST = "upload.txt"
MANIFEST_LIST = "manifests.txt"
BASE = "base"
PATCH = "patch"
WORK = ".patch"


class Refused(SystemExit):
    pass


def items_of(entry, rebuilds):
    """What a launcher fetches for `entry`: its instructions when it `rebuilds` packs and the entry has them, else its
    whole files."""
    if rebuilds and entry.get(PATCH):
        return [entry[PATCH]]
    return entry.get("parts") or [entry]


def chunks_of(entries):
    """Every chunk the entries name, the whole files' and the instructions'."""
    return [c for entry in entries for item in [*items_of(entry, False), *([entry[PATCH]] if entry.get(PATCH) else [])]
            for c in item.get("chunks", [])]


def download_bytes(entries, platform, rebuilds=True):
    """What a launcher on `platform` downloads to take every entry, a chunk of one name once."""
    chunks = {c["file"]: c["bytes"] for entry in entries
              if not packer.is_engine(entry["name"]) or entry["name"] == packer.engine_name(platform)
              for item in items_of(entry, rebuilds) for c in item.get("chunks", [])}
    return sum(chunks.values())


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


def checked_chunks(chunks, folder):
    """The chunk file names of `chunks` missing in `folder` or not matching their size and sha256."""
    missing = []
    for chunk in chunks:
        path = os.path.join(folder, chunk["file"]) if folder else ""
        if not path or not os.path.isfile(path) or os.path.getsize(path) != chunk["bytes"] or \
                packer.sha256_of(path) != chunk["sha256"]:
            missing.append(chunk["file"])
    return missing


def root_of(manifest_path):
    """The build folder whose packs/manifest.json `manifest_path` is."""
    return os.path.dirname(os.path.dirname(os.path.abspath(manifest_path)))


def patchable(base, changed):
    """(new entry, base entry) of every changed pack the base has too."""
    old = {entry["name"]: entry for entry in base.get("packs", [])}
    return [(entry, old[entry["name"]]) for entry in changed if entry["name"] in old and not entry.get("parts")]


def unlike_manifest(root, entries):
    """The files under `root` that are missing or not the ones their entries name."""
    return [entry["file"] for entry in entries
            if not os.path.isfile(os.path.join(root, entry["file"]))
            or os.path.getsize(os.path.join(root, entry["file"])) != entry["bytes"]
            or packer.sha256_of(os.path.join(root, entry["file"])) != entry["sha256"]]


def add_patches(pairs, base_root, new_root, out, level, jobs, chunk, say):
    """Names in each pair's new entry the instructions that rebuild its pack from the base's, their chunks in `out`; a
    pack whose instructions would not save a download keeps its whole file alone."""
    work = os.path.join(out, WORK)
    made = []
    for entry, before in pairs:
        file = os.path.basename(entry["file"]) + patch.SUFFIX
        target = os.path.join(work, file)
        try:
            found = patch.make(os.path.join(base_root, before["file"]), os.path.join(new_root, entry["file"]), target,
                               entry["sha256"])
        except (packer.NotAPack, patch.Unfit) as error:
            say(f"delta.py: {entry['name']}: whole file only: {error}")
            continue
        made.append((entry, found, {"file": file, "bytes": os.path.getsize(target),
                                    "sha256": packer.sha256_of(target)}))
    compress.chunk_files([item for _, _, item in made], work, out, None, level, jobs, chunk)
    for entry, found, item in made:
        whole, less = sum(c["bytes"] for c in entry["chunks"]), sum(c["bytes"] for c in item["chunks"])
        say(f"delta.py: {entry['name']}: {found.carried} of {found.entries} entries travel, {less / 1e6:.1f} MB "
            f"instead of {whole / 1e6:.1f} MB")
        if less < whole:
            entry[PATCH] = item
            continue
        for piece in item["chunks"]:
            os.unlink(os.path.join(out, piece["file"]))
    shutil.rmtree(work, ignore_errors=True)


def write_manifest(path, manifest):
    with open(path, "w") as handle:
        json.dump(manifest, handle, indent="\t")
        handle.write("\n")


def make(base_path, new_path, chunks_dir, out, key=None, pem=None, share=SHARE, expect_base=None, sign_it=True,
         say=print, platforms=None, level=compress.LEVEL, jobs=None, chunk=compress.CHUNK):
    """Writes DELTA_DIR; returns the delta manifest of the named platforms."""
    with open(base_path) as handle:
        base = json.load(handle)
    with open(new_path) as handle:
        new = json.load(handle)
    delta = plan(base, new, expect_base, platforms)
    manifests = {platform_manifest(p): delta for p in delta["platforms"]}
    chunks = {c["file"]: c for c in chunks_of(delta["packs"])}
    missing = checked_chunks(chunks.values(), chunks_dir)
    if missing:
        raise Refused(f"delta.py: refused: {len(missing)} chunks missing or not matching in {chunks_dir}, "
                      f"e.g. {', '.join(missing[:3])}")
    delta["packs"] = [dict(entry) for entry in delta["packs"]]
    pairs = patchable(base, delta["packs"])
    base_root, new_root = root_of(base_path), root_of(new_path)
    for root, entries in ((base_root, [before for _, before in pairs]), (new_root, [entry for entry, _ in pairs])):
        unlike = unlike_manifest(root, entries)
        if unlike:
            raise Refused(f"delta.py: refused: not the files the manifest of {root} names: {', '.join(unlike)}")
    if os.path.exists(out) and os.listdir(out):
        raise Refused(f"delta.py: {out} is not empty; name a new folder")
    os.makedirs(out, exist_ok=True)
    for name in chunks:
        source, target = os.path.join(chunks_dir, name), os.path.join(out, name)
        try:
            os.link(source, target)
        except OSError:
            shutil.copyfile(source, target)
    add_patches(pairs, base_root, new_root, out, level, jobs, chunk, say)
    clashes = packer.flat_clashes([*delta["packs"], *(e[PATCH] for e in delta["packs"] if e.get(PATCH))])
    if clashes:
        raise Refused(f"delta.py: refused: files of one flat name with different bytes: {', '.join(clashes)}")
    chunks = {c["file"]: c for c in chunks_of(delta["packs"])}
    signed = None
    for name in sorted(manifests):
        path = os.path.join(out, name)
        write_manifest(path, delta)
        if not sign_it:
            continue
        if signed:
            shutil.copyfile(signed + sign.SUFFIX, path + sign.SUFFIX)
        else:
            sign.sign(path, key or sign.default_key(), pem)
            signed = path
    with open(os.path.join(out, UPLOAD_LIST), "w") as handle:
        handle.write("".join(name + "\n" for name in sorted(chunks)))
    with open(os.path.join(out, MANIFEST_LIST), "w") as handle:
        handle.write("".join(name + "\n" for name in sorted(manifests)))
    say(f"delta.py: {out}: release {delta['release']} over base {delta['base']} for {', '.join(delta['platforms'])}, "
        f"{len(delta['packs'])} entries ({', '.join(e['name'] for e in delta['packs']) or 'none'}), {len(chunks)} "
        f"chunks, {sum(c['bytes'] for c in chunks.values()) / 1e6:.1f} MB; manifests {', '.join(sorted(manifests))}")
    for platform in delta["platforms"]:
        whole = download_bytes(base.get("packs", []), platform)
        rebuilding, older = (download_bytes(delta["packs"], platform, rebuilds) for rebuilds in (True, False))
        sums = (f"{platform}: a launcher that rebuilds packs downloads {rebuilding / 1e6:.1f} MB, an older one "
                f"{older / 1e6:.1f} MB, the base is {whole / 1e6:.1f} MB")
        say(f"delta.py: {sums}")
        if whole and rebuilding > share * whole:
            say(f"delta.py: note: the delta passes {100 * share:.0f} % of the base's download on {sums}; "
                f"a new base may be due")
    return delta


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--base", required=True, help="the base release's merged manifest")
    parser.add_argument("--new", required=True, help="the new release's merged, compressed manifest")
    parser.add_argument("--chunks", required=True, help="the folder of the new release's chunk files")
    parser.add_argument("--out", required=True)
    parser.add_argument("--key")
    parser.add_argument("--share", type=float, default=SHARE)
    parser.add_argument("--expect-base")
    parser.add_argument("--jobs", type=int, help="chunks of the instructions compressed at once; default every core")
    parser.add_argument("--platforms", help="the platforms this release serves (linux,windows,macos); default all")
    args = parser.parse_args(argv)
    wanted = [w.strip() for w in args.platforms.split(",") if w.strip()] if args.platforms else None
    try:
        make(args.base, args.new, args.chunks, args.out, args.key, None, args.share, args.expect_base,
             say=lambda line: print(line, file=sys.stderr), platforms=wanted,
             jobs=args.jobs)
    except Refused as refused:
        print(refused.code, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

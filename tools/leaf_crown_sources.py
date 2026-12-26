"""Preserve the exact inputs of a prepared leaf crown build in the private props library."""

import argparse
import hashlib
import json
import re
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo

from leaf_crowns import SPECIES


def inputs(manifest):
    jobs = json.loads(manifest.read_text())
    keys = [Path(job["near"]).stem for job in jobs]
    if sorted(keys) != sorted(SPECIES):
        raise ValueError("expected one prepared job per supported tree")
    root = Path(jobs[0]["near"]).parents[1]
    paths = {}
    for key, job in zip(keys, jobs, strict=True):
        if Path(job["source"]).stem != SPECIES[key]:
            raise ValueError(f"{key}: wrong source model")
        for field in ("near", "middle", "distant"):
            if not job[field] and field == "distant":
                continue
            path = Path(job[field])
            # The prepared name is canonical. A symlink may select a differently named revision.
            name = path.relative_to(root).as_posix()
            if not re.fullmatch(r"[a-z0-9_]+/[a-z0-9_]+\.json", name) or name in paths:
                raise ValueError(f"{key}: unexpected packet {name}")
            paths[name] = path
        atlas = job["atlas"]
        if not re.fullmatch(r"[a-z0-9_]+\.png", atlas):
            raise ValueError(f"{key}: unexpected atlas {atlas}")
        image = Path(job["near"]).with_name(atlas)
        paths[image.relative_to(root).as_posix()] = image
    return keys, paths


def pack(manifest, archive):
    keys, paths = inputs(manifest)
    hashes = {}
    with ZipFile(archive, "x") as out:
        for name, path in sorted(paths.items()):
            data = path.read_bytes()
            hashes[name] = hashlib.sha256(data).hexdigest()
            mode = ZIP_STORED if name.endswith(".png") else ZIP_DEFLATED
            out.writestr(ZipInfo(name), data, compress_type=mode, compresslevel=6)
        recipe = {"prepare": ["python3", "tools/leaf_crowns.py", "prepare", "DIR", *keys], "sha256": hashes}
        out.writestr(ZipInfo("recipe.json"), json.dumps(recipe, indent=2) + "\n")
    print(f"{len(keys)} trees, {len(paths)} inputs, SHA-256 {hashlib.sha256(archive.read_bytes()).hexdigest()}")


def verify(folder):
    recipe = json.loads((folder / "recipe.json").read_text())
    for name, expected in recipe["sha256"].items():
        if not re.fullmatch(r"[a-z0-9_]+/[a-z0-9_]+\.(json|png)", name):
            raise ValueError(f"unexpected input path {name}")
        if hashlib.sha256((folder / name).read_bytes()).hexdigest() != expected:
            raise ValueError(f"changed input {name}")
    keys = recipe["prepare"][4:]
    if sorted(keys) != sorted(SPECIES):
        raise ValueError("recipe and supported trees disagree")
    for key in keys:
        far = f"{key}_far/{key}_far.json"
        if (folder / far).exists() and far not in recipe["sha256"]:
            raise ValueError(f"unexpected distant packet {far}")
    print(" ".join(keys))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_subparsers(dest="action", required=True)
    save = actions.add_parser("pack", help="make a new archive from crowns-build.json")
    save.add_argument("manifest", type=Path)
    save.add_argument("archive", type=Path)
    check = actions.add_parser("verify", help="check the unpacked inputs and print the ordered species keys")
    check.add_argument("folder", type=Path)
    args = parser.parse_args()
    if args.action == "pack":
        pack(args.manifest, args.archive)
    else:
        verify(args.folder)


if __name__ == "__main__":
    main()

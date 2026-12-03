#!/usr/bin/env python3
"""Publishes a base release to the game repository's GitHub Releases as a DRAFT (FEAT.424/425, ADRs 0193 and 0199).

    python3 tools/release/publish_base.py --manifest MERGED.json --dir LINUX_BUILD [--dir WINDOWS_BUILD]
        [--repo OWNER/NAME] [--tag vRELEASE] [--stage DIR] [--apply]

Dry run by default: gathers the assets into a staging folder (hard links), writes SHA256SUMS and prints the
`gh release create` it would run. --apply runs it with --draft: the release stays invisible until someone publishes it
on GitHub (the user's call; and only once the repository is public: a private repository's assets need a token, which
the launcher must never carry).

The assets, all flat (a release page has no folders):
  manifest.json, manifest.json.sig   the merged manifest (tools/release/merge.py, then compress.py and sign.py)
  <file>.<sha12>.zst.<n>             every chunk of every entry (tools/release/compress.py), from the builds' chunks/
  launcher.x86_64, launcher.sh, launcher.exe, launcher.pck, launcher.cfg
                                     the launcher-only download (a player fetches only these; the launcher installs
                                     the rest from the chunks)
  SHA256SUMS                         sha256 of every other asset
Refused: a manifest whose signature does not verify, a chunk missing or not matching, two assets of one name with
different bytes, more than GitHub's ASSET_LIMIT assets, an asset over 2 GiB.
"""
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.dirname(HERE))
import compress  # noqa: E402
import service_addresses  # noqa: E402
import delta as delta_tool  # noqa: E402
import sign  # noqa: E402
from bake import paths  # noqa: E402

ASSET_LIMIT = 1000
ASSET_BYTES = 2 << 30
LAUNCHER_FILES = ("launcher.x86_64", "launcher.sh", "launcher.exe", "launcher.pck", "launcher.cfg")
SUMS = "SHA256SUMS"
DEFAULT_REPO = os.environ.get("RELEASE_REPOSITORY") or service_addresses.address("releases_repository")


class Refused(SystemExit):
    pass


def gather(manifest_path, dirs, stage, pem=None):
    """Links every asset into `stage` and writes SHA256SUMS; returns (manifest, asset names)."""
    if not sign.verify(manifest_path, pem):
        raise Refused(f"publish_base.py: {manifest_path}{sign.SUFFIX} is not a good signature")
    with open(manifest_path) as handle:
        manifest = json.load(handle)
    if manifest.get("kind", "base") != "base":
        raise Refused(f"publish_base.py: {manifest_path} is of kind {manifest.get('kind')}, not base")
    if os.path.exists(stage) and os.listdir(stage):
        raise Refused(f"publish_base.py: the staging folder {stage} is not empty")
    os.makedirs(stage, exist_ok=True)
    sums = {}

    def add(source, name, sha=None):
        sha = sha or compress.sha256_file(source)
        if name in sums:
            if sums[name] != sha:
                raise Refused(f"publish_base.py: two assets named {name} with different bytes")
            return
        if os.path.getsize(source) > ASSET_BYTES:
            raise Refused(f"publish_base.py: {name} is over GitHub's 2 GiB per asset")
        try:
            os.link(source, os.path.join(stage, name))
        except OSError:
            shutil.copyfile(source, os.path.join(stage, name))
        sums[name] = sha

    add(manifest_path, "manifest.json")
    add(manifest_path + sign.SUFFIX, "manifest.json.sig")
    missing = []
    for chunk in delta_tool.chunks_of(manifest.get("packs", [])):
        found = [os.path.join(d, compress.FOLDER, chunk["file"]) for d in dirs]
        found = [p for p in found if os.path.isfile(p) and os.path.getsize(p) == chunk["bytes"]]
        if not found or compress.sha256_file(found[0]) != chunk["sha256"]:
            missing.append(chunk["file"])
            continue
        add(found[0], chunk["file"], chunk["sha256"])
    if missing:
        raise Refused(f"publish_base.py: {len(missing)} chunks missing or not matching, e.g. {', '.join(missing[:3])}")
    for entry in manifest.get("packs", []):
        for item in entry.get("parts") or [entry]:
            if not item.get("chunks"):
                raise Refused(f"publish_base.py: {item['file']} has no chunks (run tools/release/compress.py)")
    for folder in dirs:
        for name in LAUNCHER_FILES:
            if os.path.isfile(os.path.join(folder, name)):
                add(os.path.join(folder, name), name)
    if len(sums) + 1 > ASSET_LIMIT:
        raise Refused(f"publish_base.py: {len(sums) + 1} assets, over GitHub's {ASSET_LIMIT}")
    with open(os.path.join(stage, SUMS), "w") as handle:
        handle.write("".join(f"{sha}  {name}\n" for name, sha in sorted(sums.items())))
    return manifest, sorted(sums) + [SUMS]


def command(repo, tag, release, stage, names):
    return ["gh", "release", "create", tag, "--draft", "--repo", repo, "--title", f"Indemma {release}",
            "--notes", f"Base release {release} (the launcher installs it; see SHA256SUMS)."] + \
           [os.path.join(stage, name) for name in names]


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--manifest", required=True)
    parser.add_argument("--dir", action="append", required=True, help="a platform's build folder (holds chunks/)")
    parser.add_argument("--repo", default=DEFAULT_REPO)
    parser.add_argument("--tag")
    parser.add_argument("--stage")
    parser.add_argument("--apply", action="store_true")
    args = parser.parse_args(argv)
    try:
        with open(args.manifest) as handle:
            release = json.load(handle)["release"]
        stage = args.stage or os.path.join(paths.storage(), "release-delta", f"base-{release}")
        manifest, names = gather(args.manifest, args.dir, stage)
    except Refused as refused:
        print(refused.code, file=sys.stderr)
        return 2
    tag = args.tag or f"v{release}"
    run = command(args.repo, tag, release, stage, names)
    total = sum(os.path.getsize(os.path.join(stage, n)) for n in names)
    print(f"publish_base.py: {len(names)} assets, {total / 1e6:.1f} MB, staged in {stage}", file=sys.stderr)
    if not args.apply:
        print("publish_base.py: dry run; would run: " + " ".join(run[:9]) + f" <{len(names)} assets>", file=sys.stderr)
        return 0
    with open(os.path.join(stage, SUMS), "rb") as handle:
        digest = hashlib.sha256(handle.read()).hexdigest()[:12]
    print(f"publish_base.py: creating the draft {tag} on {args.repo} (SHA256SUMS {digest})", file=sys.stderr)
    return subprocess.run(run).returncode


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

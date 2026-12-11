#!/usr/bin/env python3
"""Publishes a base release to the game repository's GitHub Releases as a DRAFT (FEAT.424/425, ADRs 0193 and 0199).

    python3 tools/release/publish_base.py --manifest BUILD/packs/manifest.json --dir BUILD
        [--repo OWNER/NAME] [--tag vRELEASE] [--stage DIR] [--apply]

Dry run by default: gathers the assets into a staging folder (hard links), writes SHA256SUMS and prints the
`gh release create` it would run. --apply runs it with --draft: the release stays invisible until someone publishes it
on GitHub (the user's call; and only once the repository is public: a private repository's assets need a token, which
the launcher must never carry).

The assets, all flat (a release page has no folders):
  manifest.json, manifest.json.sig   the release's one manifest (tools/release/build.sh: packer.py, compress.py, sign.py)
  <file>.<sha12>.zst.<n>             every chunk of every entry (tools/release/compress.py), from the builds' chunks/
  indemma-launcher-linux.tar.gz     the launcher-only download, one archive per platform (a player fetches only
  indemma-launcher-windows.zip      this; the launcher installs the rest from the chunks): a folder "indemma" with
                                     launcher.x86_64 + launcher.sh (executable) or launcher.exe, launcher.pck,
                                     launcher.cfg, CREDITS.md and LICENSE.txt. Made here from the builds' files, the same bytes for the same files
  indemma-launcher-macos.zip        Indemma.app, signed ad hoc on the CI Mac (tools/release/macapp/launcher_app.py),
                                     taken as it is from the macOS build folder
  SHA256SUMS                         sha256 of every other asset
Refused: a manifest whose signature does not verify, a chunk missing or not matching, two assets of one name with
different bytes, more than GitHub's ASSET_LIMIT assets, an asset over 2 GiB.
"""
import argparse
import hashlib
import gzip
import json
import os
import shutil
import subprocess
import sys
import tarfile
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.dirname(HERE))
import compress  # noqa: E402
import service_addresses  # noqa: E402
import delta as delta_tool  # noqa: E402
import sign  # noqa: E402
from bake.shared import paths  # noqa: E402

ASSET_LIMIT = 1000
ASSET_BYTES = 2 << 30
# The launcher-only download per platform: archive name, the files in it (name, executable), what marks the platform.
NOTICES = (("CREDITS.md", False), ("LICENSE.txt", False))  # build.sh's credits and the GPL: they travel with the program
LAUNCHERS = (("indemma-launcher-linux.tar.gz", (("launcher.x86_64", True), ("launcher.sh", True),
                                                 ("launcher.pck", False), ("launcher.cfg", False)) + NOTICES),
             ("indemma-launcher-windows.zip", (("launcher.exe", True), ("launcher.pck", False),
                                               ("launcher.cfg", False)) + NOTICES))
PREBUILT_LAUNCHERS = ("indemma-launcher-macos.zip",)
ARCHIVE_FOLDER = "indemma"
ARCHIVE_TIME = (2020, 1, 1, 0, 0, 0)  # a fixed time: the same files give the same archive bytes


def launcher_archive(folder, name, files, out_path):
    """Writes the launcher-only archive `name` of a build folder; False when the folder is not that platform's."""
    if not all(os.path.isfile(os.path.join(folder, f)) for f, _ in files):
        return False
    if name.endswith(".zip"):
        with zipfile.ZipFile(out_path, "w", zipfile.ZIP_DEFLATED) as archive:
            for file, executable in files:
                info = zipfile.ZipInfo(f"{ARCHIVE_FOLDER}/{file}", ARCHIVE_TIME)
                info.external_attr = (0o755 if executable else 0o644) << 16
                info.compress_type = zipfile.ZIP_DEFLATED
                with open(os.path.join(folder, file), "rb") as handle:
                    archive.writestr(info, handle.read())
        return True
    stamp = 1577836800  # ARCHIVE_TIME in UTC seconds
    with open(out_path, "wb") as raw:
        with gzip.GzipFile(fileobj=raw, mode="wb", mtime=stamp, filename="") as packed:
            with tarfile.open(fileobj=packed, mode="w", format=tarfile.PAX_FORMAT) as archive:
                for file, executable in files:
                    info = tarfile.TarInfo(f"{ARCHIVE_FOLDER}/{file}")
                    info.size = os.path.getsize(os.path.join(folder, file))
                    info.mode = 0o755 if executable else 0o644
                    info.mtime = stamp
                    with open(os.path.join(folder, file), "rb") as handle:
                        archive.addfile(info, handle)
    return True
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
    made = os.path.join(stage, ".archives")
    os.makedirs(made, exist_ok=True)
    for folder in dirs:
        for name, files in LAUNCHERS:
            path = os.path.join(made, f"{len(os.listdir(made))}-{name}")
            if launcher_archive(folder, name, files, path):
                add(path, name)
        for name in PREBUILT_LAUNCHERS:
            if os.path.isfile(os.path.join(folder, name)):
                add(os.path.join(folder, name), name)
    shutil.rmtree(made)
    if len(sums) + 1 > ASSET_LIMIT:
        raise Refused(f"publish_base.py: {len(sums) + 1} assets, over GitHub's {ASSET_LIMIT}")
    with open(os.path.join(stage, SUMS), "w") as handle:
        handle.write("".join(f"{sha}  {name}\n" for name, sha in sorted(sums.items())))
    return manifest, sorted(sums) + [SUMS]


def existing(repo, tag, run=subprocess.run):
    """The tag's release on GitHub: None when there is none, else whether it is a draft (True) or published (False).
    The tag's release workflow makes the draft first (it attaches the native libraries), so it is usually there."""
    done = run(["gh", "release", "view", tag, "--repo", repo, "--json", "isDraft"], capture_output=True, text=True)
    if done.returncode != 0:
        return None
    return bool(json.loads(done.stdout or "{}").get("isDraft"))


def command(repo, tag, release, stage, names, draft=None):
    """The gh command that puts the assets on the tag's draft: create it when there is none (`draft` None), else
    upload into the draft the workflow made. A published release is never written (Refused)."""
    files = [os.path.join(stage, name) for name in names]
    if draft is None:
        return ["gh", "release", "create", tag, "--draft", "--repo", repo, "--title", f"Indemma {release}",
                "--notes", f"Base release {release} (the launcher installs it; see SHA256SUMS)."] + files
    if not draft:
        raise Refused(f"publish_base.py: {tag} is already published on {repo}; a base is attached to a draft only")
    return ["gh", "release", "upload", tag, "--repo", repo, "--clobber"] + files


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
    try:
        run = command(args.repo, tag, release, stage, names, existing(args.repo, tag))
    except Refused as refused:
        print(refused.code, file=sys.stderr)
        return 2
    total = sum(os.path.getsize(os.path.join(stage, n)) for n in names)
    print(f"publish_base.py: {len(names)} assets, {total / 1e6:.1f} MB, staged in {stage}", file=sys.stderr)
    if not args.apply:
        print("publish_base.py: dry run; would run: " + " ".join(run[:9]) + f" <{len(names)} assets>", file=sys.stderr)
        return 0
    with open(os.path.join(stage, SUMS), "rb") as handle:
        digest = hashlib.sha256(handle.read()).hexdigest()[:12]
    print(f"publish_base.py: {run[2]} the draft {tag} on {args.repo} (SHA256SUMS {digest})", file=sys.stderr)
    return subprocess.run(run).returncode


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

#!/usr/bin/env python3
"""The data of the macOS test app (FEAT.426): the part of the private store a CI runner can be given. (Beside, not in,
tools/release/macos: that folder is part of the native libraries' key, native_store.py SOURCES.)

The store (indemma-store) is a private repository; a workflow's GITHUB_TOKEN reads only its own repository, so CI cannot
pull it. The test machine packs a small, freely redistributable part of it and keeps it on the `ci-native` draft (never a
release) beside the native libraries; CI's macOS app job fetches it by key:

    app_data.py key                    print the key: data/store.json's store commit, world pack and the PACKS' versions
    app_data.py store                  (the test machine) pack them from the store clone's git objects (not a checkout's
                                       files: nothing on disk is read but git) and upload when the draft lacks them
    app_data.py pack <tarball>         only write the tarball
    app_data.py fetch <checkout>       (CI) put the stored data into a checkout, sums and key checked; exit 1 when the
                                       draft holds none for this key (run `store` on the test machine)

What it holds: the baked world pack (data/world, the bake's outputs), the map the release loads (data/world/map.xml,
maps/current.txt of the store commit) and the CC0 packs PACKS (ground: the land's textures; mountain: rock, scree, snow
and cave stone; nature: Kenney's and Quaternius's trees and rocks). Not the models (props, creatures, items, town,
wallkits, weapons, murals, zones, animations, texture_variants, emaceart): about 3 GB, some not ours to redistribute
(emaceart), and hours of import on a runner. Rooms draw without their models.
"""
import argparse, gzip, hashlib, io, json, os, shutil, subprocess, sys, tarfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.dirname(HERE))
import native_store as ns  # noqa: E402

PACKS = ("ground", "mountain", "nature")
PREFIX = "appdata-"
FORMAT = 1
MAP = "data/world/map.xml"  # map_explorer.gd SHIPPED_MAP


def parts(root=ROOT):
    """What decides the data's bytes, all read from data/store.json (CI has nothing else)."""
    with open(os.path.join(root, "data", "store.json")) as f:
        record = json.load(f)
    packs = record["packs"]
    world = packs["world"]
    return {"kind": "macos-appdata", "format": FORMAT, "store_commit": record["commit"],
            "world": {k: world[k] for k in ("store", "commit", "sha256", "folder")},
            "packs": {name: {k: packs[name][k] for k in ("store", "sha256", "folder")} for name in PACKS}}


def asset_name(key):
    return f"{PREFIX}{key[:16]}.tar.gz"


def git(repo, *args):
    return subprocess.run(["git", "-C", repo, *args], capture_output=True, check=True).stdout


def members(repo, p):
    """[(path in the checkout, commit, path in the store)] of every file, the pack manifests checked against store.json."""
    out = []
    sources = [(p["world"], p["world"]["commit"])] + [(pack, p["store_commit"]) for pack in p["packs"].values()]
    for pack, commit in sources:
        manifest = git(repo, "show", f"{commit}:{pack['store']}.json")
        if hashlib.sha256(manifest).hexdigest() != pack["sha256"]:
            raise ValueError(f"{pack['store']}.json at {commit[:12]} is not the version data/store.json records")
        listing = git(repo, "ls-tree", "-r", "-z", "--name-only", commit, pack["store"] + "/").decode()
        for path in filter(None, listing.split("\0")):
            out.append((pack["folder"] + path[len(pack["store"]):], commit, path))
    current = git(repo, "show", f"{p['store_commit']}:maps/current.txt").decode().strip()
    out.append((MAP, p["store_commit"], f"maps/{current}"))
    return sorted(out)


def pack(repo, tarball, p=None):
    """The tarball: every member at its checkout path plus key.json; byte-identical for the same store commits."""
    p = p or parts()
    raw = io.BytesIO()
    with tarfile.open(fileobj=raw, mode="w", format=tarfile.PAX_FORMAT) as tar:
        files = [(path, git(repo, "show", f"{commit}:{source}")) for path, commit, source in members(repo, p)]
        files.append(("appdata-key.json", json.dumps({"key": ns.key_of(p), **p}, indent=1, sort_keys=True).encode()))
        for path, data in sorted(files):
            info = tarfile.TarInfo(path)
            info.size, info.mtime, info.mode = len(data), 0, 0o644
            tar.addfile(info, io.BytesIO(data))
    with open(tarball, "wb") as out:
        with gzip.GzipFile(filename="", mode="wb", fileobj=out, mtime=0) as gz:
            gz.write(raw.getvalue())
    with open(tarball + ".sha256", "w") as f:
        f.write(f"{ns.sha256_file(tarball)}  {os.path.basename(tarball)}\n")


def allowed(name, p):
    """A member may only land in the folders the data names (or be the key file)."""
    if name.startswith("/") or ".." in name.split("/"):
        return False
    folders = [p["world"]["folder"]] + [pack["folder"] for pack in p["packs"].values()]
    return name == "appdata-key.json" or any(name.startswith(folder + "/") for folder in folders)


def unpack(tarball, checkout, key, p):
    with open(tarball + ".sha256") as f:
        if f.read().split()[0] != ns.sha256_file(tarball):
            raise ValueError("the tarball's sum does not match its .sha256")
    with tarfile.open(tarball) as tar:
        names = []
        for member in tar.getmembers():
            if not member.isfile() or not allowed(member.name, p):
                raise ValueError(f"unexpected member {member.name!r}")
            names.append(member.name)
        found = json.load(tar.extractfile("appdata-key.json"))
        if found.get("key") != key:
            raise ValueError("appdata-key.json names another key")
        for member in tar.getmembers():
            if member.name == "appdata-key.json":
                continue
            dest = os.path.join(checkout, member.name)
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            with tar.extractfile(member) as src, open(dest, "wb") as out:
                shutil.copyfileobj(src, out)
    return len(names) - 1


def fetch(checkout, repo):
    p = parts(checkout)
    key = ns.key_of(p)
    name = asset_name(key)
    assets = ns.stored(repo, name)
    if assets is None:
        print(f"app_data: no {name}: run `python3 tools/release/macapp/app_data.py store` on the test machine",
              file=sys.stderr)
        return 1
    scratch = ns.scratch_dir()
    try:
        if not ns.download(repo, assets, name, scratch):
            return 1
        try:
            count = unpack(os.path.join(scratch, name), checkout, key, p)
        except (ValueError, OSError, KeyError, tarfile.TarError) as e:
            print(f"app_data: {name} refused ({e})", file=sys.stderr)
            return 1
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    print(f"app_data: {count} files from {name} (world {p['world']['store']}, packs {', '.join(PACKS)}, the map)",
          file=sys.stderr)
    return 0


def store(store_repo, repo):
    p = parts()
    key = ns.key_of(p)
    name = asset_name(key)
    _, assets = ns.store_assets(repo)
    if name in assets and name + ".sha256" in assets:
        print(f"app_data: {name} already stored", file=sys.stderr)
        return 0
    scratch = ns.scratch_dir()
    try:
        tarball = os.path.join(scratch, name)
        pack(store_repo, tarball, p)
        print(f"app_data: {name}, {os.path.getsize(tarball) // (1 << 20)} MB", file=sys.stderr)
        return ns.publish([tarball], repo)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)


def store_repo_default():
    return subprocess.run([sys.executable, os.path.join(ROOT, "tools", "store_paths.py"), "repo"],
                          capture_output=True, text=True, check=True).stdout.strip()


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("command", choices=("key", "pack", "store", "fetch"))
    parser.add_argument("paths", nargs="*")
    parser.add_argument("--repo", default=os.environ.get("GITHUB_REPOSITORY") or ns.REPO)
    parser.add_argument("--store-repo", default=None, help="the indemma-store clone (default: tools/store_paths.py repo)")
    a = parser.parse_args(argv)
    if a.command == "key":
        print(ns.key_of(parts()))
        return 0
    if a.command == "fetch":
        if len(a.paths) != 1:
            parser.error("fetch takes the checkout")
        return fetch(a.paths[0], a.repo)
    store_repo = a.store_repo or store_repo_default()
    if a.command == "pack":
        if len(a.paths) != 1:
            parser.error("pack takes the tarball")
        pack(store_repo, a.paths[0])
        return 0
    return store(store_repo, a.repo)


if __name__ == "__main__":
    sys.exit(main())

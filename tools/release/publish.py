#!/usr/bin/env python3
"""Publishes a delta (tools/release/delta.py's folder) to the game repository's `delta` release on GitHub (ADR 0572).

    python3 tools/release/publish.py DELTA_DIR [--apply] [--repo OWNER/NAME]

Dry run by default. With --apply: chunks first, then each platform's signature and manifest (uploaded beside the old
pair under other names, then renamed into place), then the chunks no published manifest names are deleted, and every
written manifest is read back as a launcher reads it.
"""
import argparse
import fcntl
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(os.path.dirname(HERE)))
import packer  # noqa: E402
import delta as delta_tool  # noqa: E402
import publish_base  # noqa: E402
import sign  # noqa: E402
from bake.shared import paths  # noqa: E402

TITLE = "Updates (the launcher reads this)"
NOTES = "What changed since the latest base release. The Indemma launcher downloads it; nothing here is for players."
MANIFEST_NAME = re.compile(r"manifest-[A-Za-z0-9._]+\.json")
ASSET_NAME = re.compile(r"[A-Za-z0-9_-][A-Za-z0-9._-]*")
NEXT = ".next"


class Refused(SystemExit):
    pass


def fetch_url(url):
    request = urllib.request.Request(url, headers={"User-Agent": "indemma-publish"})
    try:
        with urllib.request.urlopen(request, timeout=30) as answer:
            return answer.read()
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return None
        raise Refused(f"publish.py: reading {url} failed: HTTP {error.code}") from None
    except urllib.error.URLError as error:
        raise Refused(f"publish.py: reading {url} failed: {error.reason}") from None


class Release:
    def __init__(self, repo=publish_base.DEFAULT_REPO, command=None, fetch=fetch_url):
        self.repo = repo
        self.command = list(command or (shlex.split(os.environ["GH"]) if os.environ.get("GH") else ("gh",)))
        self.fetch = fetch

    def url(self, name):
        return f"https://github.com/{self.repo}/releases/download/{delta_tool.TAG}/{name}"

    def run(self, *args):
        return subprocess.run([*self.command, *args], capture_output=True, text=True)

    def checked(self, what, *args):
        result = self.run(*args)
        if result.returncode != 0:
            raise Refused(f"publish.py: {what} failed: {(result.stdout + result.stderr).strip()[-600:]}")
        return result.stdout

    def number(self):
        result = self.run("api", f"repos/{self.repo}/releases/tags/{delta_tool.TAG}")
        if result.returncode != 0:
            if "HTTP 404" in result.stdout + result.stderr:
                return None
            raise Refused(f"publish.py: asking {self.repo} for its {delta_tool.TAG} release failed: "
                          f"{(result.stdout + result.stderr).strip()[-600:]}")
        return json.loads(result.stdout)["id"]

    def assets(self):
        number = self.number()
        if number is None:
            return {}
        listed = self.checked("listing the assets", "api", "--paginate",
                              f"repos/{self.repo}/releases/{number}/assets?per_page=100", "--jq", ".[]")
        return {asset["name"]: asset for asset in (json.loads(line) for line in listed.splitlines() if line.strip())}

    def ensure(self):
        if self.number() is None:
            self.checked(f"creating the {delta_tool.TAG} release", "release", "create", delta_tool.TAG,
                         "--repo", self.repo, "--prerelease", "--latest=false", "--title", TITLE, "--notes", NOTES)

    def put(self, local):
        self.checked(f"the upload of {os.path.basename(local)}", "release", "upload", delta_tool.TAG, local,
                     "--repo", self.repo, "--clobber")

    def rename(self, asset, name):
        self.checked(f"renaming {asset['name']} to {name}", "api", "--method", "PATCH",
                     f"repos/{self.repo}/releases/assets/{asset['id']}", "-f", f"name={name}")

    def switch(self, folder, names):
        with tempfile.TemporaryDirectory() as beside:
            for name in names:
                waiting = os.path.join(beside, name + NEXT)
                shutil.copyfile(os.path.join(folder, name), waiting)
                self.put(waiting)
        assets = self.assets()
        unlisted = [name + NEXT for name in names if name + NEXT not in assets]
        if unlisted:
            raise Refused(f"publish.py: {self.repo} does not list {', '.join(unlisted)} yet; run the same publish again")
        for name in names:
            if name in assets:
                self.delete(assets[name])
            self.rename(assets[name + NEXT], name)

    def delete(self, asset):
        self.checked(f"deleting {asset['name']}", "api", "--method", "DELETE",
                     f"repos/{self.repo}/releases/assets/{asset['id']}")

    def read(self, name):
        return self.fetch(self.url(name))


def listed_manifests(folder):
    path = os.path.join(folder, delta_tool.MANIFEST_LIST)
    if not os.path.isfile(path):
        raise Refused(f"publish.py: {folder} has no {delta_tool.MANIFEST_LIST} (tools/release/delta.py writes it)")
    with open(path) as handle:
        names = [line.strip() for line in handle if line.strip()]
    bad = [n for n in names if not MANIFEST_NAME.fullmatch(n)]
    if not names or bad:
        raise Refused(f"publish.py: {path} names no manifest or names {', '.join(bad)}")
    return sorted(names)


def check_one(folder, name, pem=None):
    manifest_path = os.path.join(folder, name)
    if not os.path.isfile(manifest_path) or not os.path.isfile(manifest_path + sign.SUFFIX):
        raise Refused(f"publish.py: {folder} has no {name} and {name}{sign.SUFFIX} (tools/release/delta.py makes them)")
    if not sign.verify(manifest_path, pem):
        raise Refused(f"publish.py: {manifest_path}: the signature is not good with the keys the launcher trusts")
    with open(manifest_path) as handle:
        manifest = json.load(handle)
    if manifest.get("kind") != "delta" or not manifest.get("base"):
        raise Refused(f"publish.py: {manifest_path} is not a delta manifest (kind {manifest.get('kind')})")
    bad, big, odd = [], [], []
    for chunk in delta_tool.chunks_of(manifest["packs"]):
        path = os.path.join(folder, chunk["file"])
        if not ASSET_NAME.fullmatch(chunk["file"]):
            odd.append(chunk["file"])
        elif not os.path.isfile(path) or os.path.getsize(path) != chunk["bytes"] or \
                packer.sha256_of(path) != chunk["sha256"]:
            bad.append(chunk["file"])
        elif chunk["bytes"] >= publish_base.ASSET_BYTES:
            big.append(chunk["file"])
    if odd:
        raise Refused(f"publish.py: names GitHub would change: {', '.join(odd[:3])}")
    if bad:
        raise Refused(f"publish.py: {len(bad)} chunks missing or not matching in {folder}, e.g. {', '.join(bad[:3])}")
    if big:
        raise Refused(f"publish.py: chunks of 2 GiB or more, over GitHub's asset limit: {', '.join(big[:3])}")
    return manifest


def check_local(folder, pem=None):
    return {name: check_one(folder, name, pem) for name in listed_manifests(folder)}


def chunks_by_name(manifests):
    return {c["file"]: c for m in manifests if m for c in delta_tool.chunks_of(m["packs"])}


def there(asset, chunk):
    return asset is not None and asset.get("state") == "uploaded" and asset.get("size") == chunk["bytes"]


def plan(local, published, assets, local_bytes=None, published_bytes=None):
    local_bytes, published_bytes = local_bytes or {}, published_bytes or {}
    problems, writes = [], []
    for name, manifest in local.items():
        live = published.get(name)
        serial, live_serial = int(manifest.get("serial", 0)), int(live.get("serial", 0)) if live else -1
        if serial < live_serial:
            problems.append(f"{name}: serial {serial} (release {manifest.get('release')}) is below the published "
                            f"{live_serial} (release {live.get('release')})")
        elif serial == live_serial and local_bytes.get(name) != published_bytes.get(name):
            problems.append(f"{name}: serial {serial} is published already with other bytes")
        elif serial > live_serial:
            writes.append(name)
    after = dict(published)
    after.update({name: local[name] for name in writes})
    kept = chunks_by_name(after.values())
    written = chunks_by_name(local[name] for name in writes)
    uploads = sorted(name for name, chunk in written.items() if not there(assets.get(name), chunk))
    lost = sorted(name for name, chunk in kept.items() if name not in written and not there(assets.get(name), chunk))
    if lost:
        problems.append(f"a published manifest names chunks the release no longer holds: {', '.join(lost[:3])}")
    manifest_files = {n for name in after if after[name] for n in (name, name + sign.SUFFIX)}
    waiting = {n + NEXT for name in writes for n in (name, name + sign.SUFFIX)}
    deletes = sorted(set(assets) - set(kept) - manifest_files - waiting)
    total = len(set(assets) | set(uploads) | manifest_files | waiting)
    if total > publish_base.ASSET_LIMIT:
        problems.append(f"{total} assets while publishing, over GitHub's {publish_base.ASSET_LIMIT}")
    if problems:
        raise Refused("publish.py: refused:\n  " + "\n  ".join(problems))
    return writes, uploads, deletes


def lock(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    handle = open(path, "w")
    try:
        fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        handle.close()
        raise Refused(f"publish.py: another publish holds {path}") from None
    return handle


def describe(manifest):
    return f"release {manifest['release']} (serial {manifest.get('serial', 0)})" if manifest else "nothing"


def publish(folder, release, apply=False, pem=None, state=None, say=print):
    local = check_local(folder, pem)
    local_bytes = {}
    for name in local:
        with open(os.path.join(folder, name), "rb") as handle:
            local_bytes[name] = handle.read()
    state = state or os.path.join(paths.storage(), "release-delta")
    held = lock(os.path.join(state, "publish.lock"))
    try:
        assets = release.assets()
        published, published_bytes = {}, {}
        for name in sorted(set(local) | {n for n in assets if MANIFEST_NAME.fullmatch(n)}):
            body = release.read(name)
            if body is None and name in assets:
                raise Refused(f"publish.py: {name} is on the release but {release.url(name)} does not serve it")
            published_bytes[name] = body
            published[name] = json.loads(body) if body else None
        writes, uploads, deletes = plan(local, published, assets, local_bytes, published_bytes)
        for name in sorted(published):
            change = f"-> {describe(local[name])}" if name in writes else "stays"
            say(f"publish.py: {name}: {describe(published[name])} {change}")
        size = sum(os.path.getsize(os.path.join(folder, n)) for n in uploads)
        say(f"publish.py: {len(uploads)} chunks to upload ({size / 1e6:.1f} MB), then {len(writes)} signatures and "
            f"manifests, then {len(deletes)} old assets deleted")
        if not apply:
            for name in deletes:
                say(f"  would delete {name}")
            say("publish.py: dry run, nothing changed (--apply to publish)")
            return uploads, deletes
        release.ensure()
        for name in uploads:
            release.put(os.path.join(folder, name))
            say(f"  uploaded {name}")
        for name in writes:
            release.switch(folder, [name + sign.SUFFIX, name])
            say(f"  switched: {name} names {describe(local[name])}")
        for name in deletes:
            release.delete(assets[name])
            say(f"  deleted {name}")
        for name in writes:
            if release.read(name) != local_bytes[name]:
                raise Refused(f"publish.py: {release.url(name)} does not serve the manifest just published")
            with open(os.path.join(folder, name + sign.SUFFIX), "rb") as handle:
                if release.read(name + sign.SUFFIX) != handle.read():
                    raise Refused(f"publish.py: {release.url(name + sign.SUFFIX)} does not serve the signature published")
        say(f"publish.py: published {', '.join(writes) or 'nothing new'}; read back")
        return uploads, deletes
    finally:
        held.close()


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("folder")
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--repo", default=publish_base.DEFAULT_REPO)
    args = parser.parse_args(argv)
    try:
        publish(args.folder, Release(args.repo), args.apply, say=lambda line: print(line, file=sys.stderr))
    except Refused as refused:
        print(refused.code, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

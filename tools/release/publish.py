#!/usr/bin/env python3
"""Publishes a delta (tools/release/delta.py's folder) to the R2 bucket's delta/ (FEAT.424, ADR 0193, ADR 0537).

    python3 tools/release/publish.py DELTA_DIR [--apply] [--bucket indemma-releases] [--url WORKER_URL/delta]
        [--budget-gb 5] [--over-budget]

The folder holds one or more delta manifests (manifests.txt names them): manifest-<platform>.json, the delta a launcher
on that platform reads, and manifest.json, the one launchers from before ADR 0537 read on every platform. Dry run by
default: reads the manifests published now (manifest.json and manifest-<platform>.json for every platform the folder's
manifests name), says what would be uploaded, switched and deleted, and changes nothing. With --apply, in this order:
  1. every manifest's signature is verified against the keys the launcher trusts (sign.py), its kind is "delta", and
     every chunk it names is in DELTA_DIR with its size and sha256, none over R2's 300 MiB per upload;
  2. refused: a manifest whose serial is below the published one of its name, or equal with other bytes (never
     backwards); a launcher refresh (`launcher_refresh`) whose release is not the one its readers stand on (the
     published manifest of its name, else manifest.json, else the base); a folder without manifest.json while the published one is missing or was made before ADR 0537 (no
     `platforms`): launchers from before it read only manifest.json, on every platform, and must get a launcher that
     reads its own platform's manifest first; delta.py --refresh-held makes that manifest.json;
  3. the chunk objects no published manifest names are uploaded (chunk names carry the whole file's sha, so a chunk
     another manifest names is the same bytes and stays);
  4. each manifest-<platform>.json (its signature first), then manifest.json LAST: the switch. Until then launchers read
     the old manifests whole; a manifest the folder does not hold (a platform held on its release) stays as it is;
  5. the objects no manifest published after the switch names, and the uploads of a publish that broke before its
     switch (the journal), are deleted: one delta per platform, never a chain ("Old gone, new uploaded", the user,
     2026-11-30). The budget counts every chunk the published manifests name;
  6. every manifest written and its signature are read back (from the bucket, and through the Worker with --url, which
     must serve them with a cache of at most a minute) and checked again.
One publish at a time: a lock file (<storage>/release-delta/publish.lock) is held for the whole run; the journal
(<storage>/release-delta/publish-journal.json) lists the objects uploaded and not yet switched.

The bucket is written with wrangler (`npx --yes wrangler r2 object put|get|delete <bucket>/<key> --remote`), signed in
with the Cloudflare login already on the release machine (wrangler's OAuth; the user, 2026-12-02: no other key). wrangler
has no listing of a bucket's objects, so what the bucket holds is known from the published manifests and the journal.
WRANGLER (an environment variable, words split on spaces) names another command; the tests use a stand-in over a local
folder, never the real bucket.
"""
import argparse
import fcntl
import json
import os
import shlex
import subprocess
import sys
import tempfile
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(os.path.dirname(HERE)))
import packer  # noqa: E402
import delta as delta_tool  # noqa: E402
import sign  # noqa: E402
from bake.shared import paths  # noqa: E402

MANIFEST = delta_tool.MANIFEST
SIGNATURE = MANIFEST + sign.SUFFIX
BUCKET = "indemma-releases"  # made 2026-12-02 with the user's go
PREFIX = "delta"
WRANGLER = ("npx", "--yes", "wrangler")
UPLOAD_LIMIT = 300 << 20  # wrangler r2 object put takes at most 300 MiB an object; chunks are at most about 128 MiB
ABSENT = "The specified key does not exist"


class Refused(SystemExit):
    pass


class Bucket:
    """The bucket's delta/ through wrangler."""

    def __init__(self, bucket=BUCKET, command=None):
        self.bucket = bucket
        self.command = list(command or (shlex.split(os.environ["WRANGLER"]) if os.environ.get("WRANGLER")
                                        else WRANGLER))

    def path(self, name):
        return f"{self.bucket}/{PREFIX}/{name}"

    def run(self, *args):
        result = subprocess.run([*self.command, "r2", "object", *args, "--remote"], capture_output=True, text=True)
        return result.returncode, (result.stdout or "") + (result.stderr or "")

    def put(self, local, name):
        if os.path.getsize(local) > UPLOAD_LIMIT:
            raise Refused(f"publish.py: {name} is {os.path.getsize(local) >> 20} MiB, over the 300 MiB wrangler uploads")
        code, said = self.run("put", self.path(name), f"--file={local}")
        if code != 0:
            raise Refused(f"publish.py: the upload of {name} failed: {said.strip()[-600:]}")

    def delete(self, name):
        code, said = self.run("delete", self.path(name))
        if code != 0 and ABSENT not in said:
            raise Refused(f"publish.py: deleting {name} failed: {said.strip()[-600:]}")

    def read(self, name):
        """The object's bytes, None when it is not there."""
        with tempfile.TemporaryDirectory(prefix="publish-") as folder:
            target = os.path.join(folder, "object")
            code, said = self.run("get", self.path(name), f"--file={target}")
            if code != 0:
                if ABSENT in said:
                    return None
                raise Refused(f"publish.py: reading {name} failed: {said.strip()[-600:]}")
            with open(target, "rb") as handle:
                return handle.read()


def listed_manifests(folder):
    """The manifest names of `folder` (manifests.txt), manifest.json last."""
    path = os.path.join(folder, delta_tool.MANIFEST_LIST)
    if not os.path.isfile(path):
        raise Refused(f"publish.py: {folder} has no {delta_tool.MANIFEST_LIST} (tools/release/delta.py writes it)")
    with open(path) as handle:
        names = [line.strip() for line in handle if line.strip()]
    bad = [n for n in names if n != MANIFEST and not (n.startswith("manifest-") and n.endswith(".json") and "/" not in n)]
    if not names or bad:
        raise Refused(f"publish.py: {path} names no manifest or names {', '.join(bad)}")
    return sorted(names, key=lambda n: (n == MANIFEST, n))


def check_one(folder, name, pem=None):
    """The delta manifest `name` of `folder`, verified: its signature, its kind, every chunk there with its sums and
    size."""
    manifest_path = os.path.join(folder, name)
    if not os.path.isfile(manifest_path) or not os.path.isfile(manifest_path + sign.SUFFIX):
        raise Refused(f"publish.py: {folder} has no {name} and {name}{sign.SUFFIX} (tools/release/delta.py makes them)")
    if not sign.verify(manifest_path, pem):
        raise Refused(f"publish.py: {manifest_path}: the signature is not good with the keys the launcher trusts")
    with open(manifest_path) as handle:
        manifest = json.load(handle)
    if manifest.get("kind") != "delta" or not manifest.get("base"):
        raise Refused(f"publish.py: {manifest_path} is not a delta manifest (kind {manifest.get('kind')})")
    bad, big = [], []
    for chunk in delta_tool.chunks_of(manifest["packs"]):
        path = os.path.join(folder, chunk["file"])
        if not os.path.isfile(path) or os.path.getsize(path) != chunk["bytes"] or \
                packer.sha256_of(path) != chunk["sha256"]:
            bad.append(chunk["file"])
        elif chunk["bytes"] > UPLOAD_LIMIT:
            big.append(chunk["file"])
    if bad:
        raise Refused(f"publish.py: {len(bad)} chunks missing or not matching in {folder}, e.g. {', '.join(bad[:3])}")
    if big:
        raise Refused(f"publish.py: chunks over the 300 MiB wrangler uploads (compress.py makes ones of at most about 128 MiB): "
                      f"{', '.join(big[:3])}")
    return manifest


def check_local(folder, pem=None):
    """Every manifest of `folder` by name, verified (check_one), manifest.json last."""
    return {name: check_one(folder, name, pem) for name in listed_manifests(folder)}


def live_names(manifests):
    """The manifest names to read from the bucket: manifest.json and the per-platform one of every platform the
    manifests name."""
    platforms = set()
    for manifest in manifests.values():
        platforms.update(manifest.get("platforms") or [])
        platforms.update(manifest.get("base_platforms") or [])
    return sorted({MANIFEST, *(delta_tool.platform_manifest(p) for p in platforms)}, key=lambda n: (n == MANIFEST, n))


def chunk_names(manifests):
    return {c["file"] for m in manifests if m for c in delta_tool.chunks_of(m["packs"])}


def plan(local, published, pending=(), local_bytes=None, published_bytes=None):
    """(writes, uploads, deletes): manifest names to write, chunk names to upload, object names to delete after the
    switch; or Refused. `local` and `published` map manifest names to manifests (None when none is published),
    `pending` holds the uploads of a publish that broke before its switch; the bytes maps tell an unchanged manifest."""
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
    for name in writes:
        if not local[name].get("launcher_refresh"):
            continue
        live = published.get(name) or published.get(MANIFEST)
        stands_on = live.get("release") if live else local[name].get("base")
        if local[name].get("release") != stands_on:
            problems.append(f"{name}: a launcher refresh of release {local[name].get('release')}, but the launchers "
                            f"reading it stand on {stands_on}: a refresh never changes a release (--refresh-held "
                            f"names the published legacy delta manifest)")
    after = dict(published)
    after.update(local)
    legacy = after.get(MANIFEST)
    if MANIFEST not in local and (legacy is None or "platforms" not in legacy):
        problems.append(f"a release without {MANIFEST} while the published one is "
                        f"{'missing' if legacy is None else 'from before ADR 0537'}: launchers that read only it need "
                        f"the launcher refresh (delta.py --refresh-held)")
    if problems:
        raise Refused("publish.py: refused:\n  " + "\n  ".join(problems))
    before = chunk_names(published.values())
    kept = chunk_names(after.values())
    uploads = sorted(chunk_names(local[n] for n in writes) - before)
    deletes = sorted((before | set(pending)) - kept)
    return writes, uploads, deletes


def lock(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    handle = open(path, "w")
    try:
        fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        handle.close()
        raise Refused(f"publish.py: another publish holds {path}")
    return handle


def read_journal(path):
    if not os.path.isfile(path):
        return []
    with open(path) as handle:
        return list(json.load(handle).get("uploaded", []))


def write_journal(path, uploaded):
    with open(path + ".tmp", "w") as handle:
        json.dump({"uploaded": sorted(uploaded)}, handle)
    os.replace(path + ".tmp", path)


def verify_bytes(manifest_bytes, signature_bytes, pem, where):
    with tempfile.TemporaryDirectory(prefix="publish-") as folder:
        path = os.path.join(folder, MANIFEST)
        with open(path, "wb") as handle:
            handle.write(manifest_bytes)
        with open(path + sign.SUFFIX, "wb") as handle:
            handle.write(signature_bytes)
        if not sign.verify(path, pem):
            raise Refused(f"publish.py: the manifest read back from {where} does not verify")


def fetch_url(url):
    """The body and the Cache-Control header of `url`."""
    request = urllib.request.Request(url, headers={"User-Agent": "indemma-publish"})
    with urllib.request.urlopen(request, timeout=30) as answer:
        return answer.read(), answer.headers.get("Cache-Control", "")


def short_lived(cache_control):
    """Whether a Cache-Control header lets a manifest switch within a minute."""
    words = [w.strip() for w in cache_control.lower().split(",")]
    ages = [w.partition("=")[2] for w in words if w.startswith("max-age=")]
    return "immutable" not in words and len(ages) == 1 and ages[0].isdigit() and int(ages[0]) <= 60


def describe(manifest):
    return f"release {manifest['release']} (serial {manifest.get('serial', 0)})" if manifest else "nothing"


def publish(folder, bucket, apply=False, pem=None, url=None, budget_gb=delta_tool.BUDGET_GB, over_budget=False,
            state=None, say=print):
    """Publishes `folder` to `bucket` (a Bucket); returns (uploads, deletes). `state` holds the lock and journal."""
    local = check_local(folder, pem)
    local_bytes = {}
    for name in local:
        with open(os.path.join(folder, name), "rb") as handle:
            local_bytes[name] = handle.read()
    state = state or os.path.join(paths.storage(), "release-delta")
    held = lock(os.path.join(state, "publish.lock"))
    journal = os.path.join(state, "publish-journal.json")
    try:
        published, published_bytes = {}, {}
        for name in live_names(local):
            body = bucket.read(name)
            published_bytes[name] = body
            published[name] = json.loads(body) if body else None
        pending = read_journal(journal)
        writes, uploads, deletes = plan(local, published, pending, local_bytes, published_bytes)
        after = dict(published)
        after.update({name: local[name] for name in writes})
        size = sum(c["bytes"] for c in {c["file"]: c for m in after.values() if m
                                        for c in delta_tool.chunks_of(m["packs"])}.values())
        if size > budget_gb * 1e9 and not over_budget:
            raise Refused(f"publish.py: the published deltas would be {size / 1e9:.2f} GB, over the {budget_gb:g} GB "
                          f"budget")
        for name in live_names(local):
            change = f"-> {describe(local[name])}" if name in writes else "stays"
            say(f"publish.py: {name}: {describe(published.get(name))} {change}")
        say(f"publish.py: {len(uploads)} chunks to upload ({sum(os.path.getsize(os.path.join(folder, n)) for n in uploads) / 1e6:.1f} MB), "
            f"then {len(writes)} signatures and manifests ({MANIFEST} last), then {len(deletes)} old objects deleted")
        if not apply:
            for name in deletes:
                say(f"  would delete {name}")
            say("publish.py: dry run, nothing changed (--apply to publish)")
            return uploads, deletes
        uploaded = set(pending)
        for name in uploads:
            uploaded.add(name)
            write_journal(journal, uploaded)
            bucket.put(os.path.join(folder, name), name)
            say(f"  uploaded {name}")
        write_journal(journal, uploaded | set(deletes))
        for name in writes:
            bucket.put(os.path.join(folder, name + sign.SUFFIX), name + sign.SUFFIX)
            bucket.put(os.path.join(folder, name), name)
            say(f"  switched: {name} names {describe(local[name])}")
        write_journal(journal, deletes)
        for name in deletes:
            bucket.delete(name)
            say(f"  deleted {name}")
        write_journal(journal, [])
        for name in writes:
            sources = [("the bucket", bucket.read(name), bucket.read(name + sign.SUFFIX))]
            if url:
                body, cache = fetch_url(url.rstrip("/") + "/" + name)
                signature, signature_cache = fetch_url(url.rstrip("/") + "/" + name + sign.SUFFIX)
                if not short_lived(cache) or not short_lived(signature_cache):
                    raise Refused(f"publish.py: {url} serves {name} with Cache-Control '{cache}' / "
                                  f"'{signature_cache}': deploy the releases Worker of ADR 0537 (a minute's cache)")
                sources.append((url, body, signature))
            for where, body, signature in sources:
                if body != local_bytes[name] or signature is None:
                    raise Refused(f"publish.py: {name} read back from {where} is not the one published (a cache?)")
                verify_bytes(body, signature, pem, where)
        say(f"publish.py: published {', '.join(writes) or 'nothing new'}; read back and verified")
        return uploads, deletes
    finally:
        held.close()


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("folder")
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--bucket", default=BUCKET)
    parser.add_argument("--url", help="the Worker's delta URL, to read the manifest back through it")
    parser.add_argument("--budget-gb", type=float, default=delta_tool.BUDGET_GB)
    parser.add_argument("--over-budget", action="store_true")
    args = parser.parse_args(argv)
    try:
        publish(args.folder, Bucket(args.bucket), args.apply, url=args.url, budget_gb=args.budget_gb,
                over_budget=args.over_budget, say=lambda line: print(line, file=sys.stderr))
    except Refused as refused:
        print(refused.code, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

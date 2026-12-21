#!/usr/bin/env python3
"""Publishes a delta (tools/release/delta.py's folder) to the R2 bucket's delta/ (FEAT.424, ADR 0193).

    python3 tools/release/publish.py DELTA_DIR [--apply] [--bucket indemma-releases] [--url WORKER_URL/delta]
        [--budget-gb 5] [--over-budget]

Dry run by default: reads the delta published now (delta/manifest.json in the bucket), says what would be uploaded and
deleted, and changes nothing. With --apply, in this order:
  1. the delta manifest's signature is verified against the keys the launcher trusts (sign.py), its kind is "delta",
     and every chunk it names is in DELTA_DIR with its size and sha256, none over R2's 300 MiB per upload;
  2. the chunk objects the published delta does not name are uploaded (chunk names carry the whole file's sha, so a
     chunk the old delta names is the same bytes and stays);
  3. manifest.json.sig, then manifest.json LAST: the switch. Until then launchers read the old delta whole;
  4. the objects the old delta named that the new one does not, and the uploads of a publish that broke before its
     switch (the journal), are deleted: one delta, never a chain ("Old gone, new uploaded", the user, 2026-11-30);
  5. manifest and signature are read back (from the bucket, and through the Worker with --url) and checked again.
One publish at a time: a lock file (<storage>/release-delta/publish.lock) is held for the whole run; the journal
(<storage>/release-delta/publish-journal.json) lists the objects uploaded and not yet switched.

The bucket is written with wrangler (`npx --yes wrangler r2 object put|get|delete <bucket>/<key> --remote`), signed in
with the Cloudflare login already on the release machine (wrangler's OAuth; the user, 2026-12-02: no other key). wrangler
has no listing of a bucket's objects, so what the bucket holds is known from the published manifest and the journal.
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
import compress  # noqa: E402
import packer  # noqa: E402
import delta as delta_tool  # noqa: E402
import sign  # noqa: E402
from bake.shared import paths  # noqa: E402

MANIFEST = "manifest.json"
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


def check_local(folder, pem=None):
    """The delta manifest of `folder`, verified: its signature, its kind, every chunk there with its sums and size."""
    manifest_path = os.path.join(folder, MANIFEST)
    if not os.path.isfile(manifest_path) or not os.path.isfile(manifest_path + sign.SUFFIX):
        raise Refused(f"publish.py: {folder} has no {MANIFEST} and {SIGNATURE} (tools/release/delta.py makes them)")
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


def plan(manifest, published, pending=()):
    """(uploads, deletes): chunk names to upload, object names to delete after the switch. `published` is the delta
    manifest in the bucket now (or None), `pending` the uploads of a publish that broke before its switch."""
    new = {c["file"] for c in delta_tool.chunks_of(manifest["packs"])}
    old = {c["file"] for c in delta_tool.chunks_of(published["packs"])} if published else set()
    uploads = sorted(new - old)
    deletes = sorted((old | set(pending)) - new)
    return uploads, deletes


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
    request = urllib.request.Request(url, headers={"User-Agent": "indemma-publish"})
    with urllib.request.urlopen(request, timeout=30) as answer:
        return answer.read()


def publish(folder, bucket, apply=False, pem=None, url=None, budget_gb=delta_tool.BUDGET_GB, over_budget=False,
            state=None, say=print):
    """Publishes `folder` to `bucket` (a Bucket); returns (uploads, deletes). `state` holds the lock and journal."""
    manifest = check_local(folder, pem)
    size = delta_tool.download_bytes(manifest["packs"])
    if size > budget_gb * 1e9 and not over_budget:
        raise Refused(f"publish.py: the delta is {size / 1e9:.2f} GB, over the {budget_gb:g} GB budget")
    state = state or os.path.join(paths.storage(), "release-delta")
    held = lock(os.path.join(state, "publish.lock"))
    journal = os.path.join(state, "publish-journal.json")
    try:
        body = bucket.read(MANIFEST)
        published = json.loads(body) if body else None
        pending = read_journal(journal)
        uploads, deletes = plan(manifest, published, pending)
        say(f"publish.py: release {manifest['release']} over base {manifest['base']} (published now: "
            f"{published['release'] if published else 'nothing'}): {len(uploads)} chunks to upload "
            f"({sum(os.path.getsize(os.path.join(folder, n)) for n in uploads) / 1e6:.1f} MB), then the signature and "
            f"the manifest, then {len(deletes)} old objects deleted")
        if not apply:
            for name in deletes:
                say(f"  would delete {name}")
            say("publish.py: dry run, nothing changed (--apply to publish)")
            return uploads, deletes
        uploaded = set(pending)
        for name in uploads:
            uploaded.add(name)
            write_journal(journal, uploaded)  # before the upload: a broken one is cleaned up by the next publish
            bucket.put(os.path.join(folder, name), name)
            say(f"  uploaded {name}")
        bucket.put(os.path.join(folder, SIGNATURE), SIGNATURE)
        bucket.put(os.path.join(folder, MANIFEST), MANIFEST)
        write_journal(journal, set(pending) - set(uploads))
        say(f"  switched: {MANIFEST} names release {manifest['release']}")
        for name in deletes:
            bucket.delete(name)
            say(f"  deleted {name}")
        write_journal(journal, [])
        with open(os.path.join(folder, MANIFEST), "rb") as handle:
            local = handle.read()
        sources = [("the bucket", bucket.read(MANIFEST), bucket.read(SIGNATURE))]
        if url:
            sources.append((url, fetch_url(url.rstrip("/") + "/" + MANIFEST),
                            fetch_url(url.rstrip("/") + "/" + SIGNATURE)))
        for where, body, signature in sources:
            if body != local or signature is None:
                raise Refused(f"publish.py: the manifest read back from {where} is not the one published (a cache?)")
            verify_bytes(body, signature, pem, where)
        say(f"publish.py: published release {manifest['release']}; read back and verified")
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

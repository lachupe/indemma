#!/usr/bin/env python3
"""Publishes a delta (tools/release/delta.py's folder) to the R2 bucket's delta/ (FEAT.424, ADR 0193).

    python3 tools/release/publish.py DELTA_DIR [--apply] [--env PATH] [--target REMOTE] [--url WORKER_URL/delta]
        [--budget-gb 5] [--over-budget]

Dry run by default: says what would be uploaded and deleted (reading the bucket's listing when the credentials are
there) and changes nothing. With --apply, in this order:
  1. the delta manifest's signature is verified against the keys the launcher trusts (sign.py), its kind is "delta",
     and every chunk it names is in DELTA_DIR with its size and sha256;
  2. the chunk objects the bucket does not have are uploaded (chunk names carry the whole file's sha, so an object
     already there under that name is the same bytes and is skipped; one of another size is refused);
  3. manifest.json.sig, then manifest.json LAST: the switch. Until then launchers read the old delta whole;
  4. the delta/ objects the new manifest does not name are deleted (one delta, never a chain: "Old gone, new uploaded",
     the user, 2026-11-30);
  5. manifest and signature are read back (from the bucket, and through the Worker with --url) and checked again.
One publish at a time: a lock file (<storage>/release-delta/publish.lock) is held for the whole run.

The bucket is reached through R2's S3 API with rclone (multipart for big objects). The credentials come from an env file
OUTSIDE every git tree (default <keep>/release-signing/r2.env, mode 600; a path inside a repository is refused):
R2_ACCOUNT_ID, R2_ACCESS_KEY_ID, R2_SECRET_ACCESS_KEY (a token scoped to the releases bucket, Object Read & Write)
and R2_BUCKET (default indemma-releases). They reach rclone through its environment only (a remote built on the
fly, never a config file on disk), and every line this tool prints has their values blanked.
--target names another rclone destination instead (a local folder in the tests; never the real bucket there).
"""
import argparse
import fcntl
import json
import os
import subprocess
import sys
import tempfile
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(os.path.dirname(HERE)))
import compress  # noqa: E402
import delta as delta_tool  # noqa: E402
import sign  # noqa: E402
from bake import paths  # noqa: E402

MANIFEST = "manifest.json"
SIGNATURE = MANIFEST + sign.SUFFIX
ENV_IN_KEEP = os.path.join("release-signing", "r2.env")
REMOTE = "indemmar2"
PREFIX = "delta"
NEEDED = ("R2_ACCOUNT_ID", "R2_ACCESS_KEY_ID", "R2_SECRET_ACCESS_KEY")
BUCKET = "indemma-releases"  # R2_BUCKET when the file names none (made 2026-12-02 with the user's go)


class Refused(SystemExit):
    pass


def default_env():
    return os.environ.get("R2_ENV_FILE") or os.path.join(paths.keep(), ENV_IN_KEEP)


def read_env(path):
    """The credentials of `path` (KEY=VALUE lines); Refused when the file is inside a git tree, missing or short."""
    repository = sign.repository_of(path)
    if repository:
        raise Refused(f"publish.py: the credentials file {path} is inside the repository {repository}; keep it "
                      f"outside every repository (keep/release-signing/)")
    if not os.path.isfile(path):
        raise Refused(f"publish.py: no credentials file at {path} (the R2 token the user makes in the dashboard)")
    values = {}
    with open(path) as handle:
        for line in handle:
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                key, value = line.split("=", 1)
                values[key.strip().removeprefix("export ").strip()] = value.strip().strip("'\"")
    missing = [key for key in NEEDED if not values.get(key)]
    if missing:
        raise Refused(f"publish.py: {path} lacks {', '.join(missing)}")
    values.setdefault("R2_BUCKET", BUCKET)
    if os.stat(path).st_mode & 0o077:
        print(f"publish.py: note: {path} can be read by others (chmod 600)", file=sys.stderr)
    return values


def rclone_env(values):
    """rclone's environment for the R2 remote, built on the fly: the S3 settings, never written to a config file."""
    name = REMOTE.upper()
    return {f"RCLONE_CONFIG_{name}_TYPE": "s3", f"RCLONE_CONFIG_{name}_PROVIDER": "Cloudflare",
            f"RCLONE_CONFIG_{name}_ACCESS_KEY_ID": values["R2_ACCESS_KEY_ID"],
            f"RCLONE_CONFIG_{name}_SECRET_ACCESS_KEY": values["R2_SECRET_ACCESS_KEY"],
            f"RCLONE_CONFIG_{name}_ENDPOINT": f"https://{values['R2_ACCOUNT_ID']}.r2.cloudflarestorage.com",
            f"RCLONE_CONFIG_{name}_NO_CHECK_BUCKET": "true"}


class Remote:
    """rclone on one destination folder; every message has the secrets blanked."""

    def __init__(self, target, env=None, secrets=()):
        self.target = target.rstrip("/")
        self.env = dict(os.environ, **(env or {}))
        self.secrets = [s for s in secrets if s]

    def clean(self, text):
        for secret in self.secrets:
            text = text.replace(secret, "***")
        return text

    def run(self, *args, binary=False):
        result = subprocess.run(["rclone", *args], env=self.env, capture_output=True)
        if result.returncode != 0:
            raise Refused(f"publish.py: rclone {args[0]} failed: "
                          f"{self.clean(result.stderr.decode(errors='replace')).strip()[-600:]}")
        return result.stdout if binary else result.stdout.decode()

    def path(self, name):
        return f"{self.target}/{name}"

    def listing(self):
        """Object name to size under the target; empty when the folder is not there yet."""
        result = subprocess.run(["rclone", "lsjson", "--files-only", self.target], env=self.env, capture_output=True)
        if result.returncode == 3:  # directory not found: nothing published yet
            return {}
        if result.returncode != 0:
            raise Refused(f"publish.py: rclone lsjson failed: {self.clean(result.stderr.decode(errors='replace'))}")
        return {item["Path"]: int(item["Size"]) for item in json.loads(result.stdout or "[]")}

    def put(self, local, name):
        self.run("copyto", "--no-traverse", local, self.path(name))

    def delete(self, name):
        self.run("deletefile", self.path(name))

    def read(self, name):
        return self.run("cat", self.path(name), binary=True)


def check_local(folder, pem=None):
    """The delta manifest of `folder`, verified: its signature, its kind, every chunk there with its sums."""
    manifest_path = os.path.join(folder, MANIFEST)
    if not os.path.isfile(manifest_path) or not os.path.isfile(manifest_path + sign.SUFFIX):
        raise Refused(f"publish.py: {folder} has no {MANIFEST} and {SIGNATURE} (tools/release/delta.py makes them)")
    if not sign.verify(manifest_path, pem):
        raise Refused(f"publish.py: {manifest_path}: the signature is not good with the keys the launcher trusts")
    with open(manifest_path) as handle:
        manifest = json.load(handle)
    if manifest.get("kind") != "delta" or not manifest.get("base"):
        raise Refused(f"publish.py: {manifest_path} is not a delta manifest (kind {manifest.get('kind')})")
    bad = []
    for chunk in delta_tool.chunks_of(manifest["packs"]):
        path = os.path.join(folder, chunk["file"])
        if not os.path.isfile(path) or os.path.getsize(path) != chunk["bytes"] or \
                compress.sha256_file(path) != chunk["sha256"]:
            bad.append(chunk["file"])
    if bad:
        raise Refused(f"publish.py: {len(bad)} chunks missing or not matching in {folder}, e.g. {', '.join(bad[:3])}")
    return manifest


def plan(manifest, listing):
    """(uploads, deletes): chunk names to upload, object names to delete after the switch."""
    chunks = {c["file"]: c["bytes"] for c in delta_tool.chunks_of(manifest["packs"])}
    clash = [name for name, size in chunks.items() if name in listing and listing[name] != size]
    if clash:
        raise Refused(f"publish.py: objects already there with another size (names are immutable): {', '.join(clash)}")
    uploads = sorted(name for name in chunks if name not in listing)
    keep = set(chunks) | {MANIFEST, SIGNATURE}
    deletes = sorted(name for name in listing if name not in keep)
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


def read_back(manifest_bytes, signature_bytes, pem, where):
    """Checks that the bytes read back are the local ones and still verify."""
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


def publish(folder, remote, apply=False, pem=None, url=None, budget_gb=delta_tool.BUDGET_GB, over_budget=False,
            lock_path=None, say=print):
    """Publishes `folder` to `remote` (a Remote); returns (uploads, deletes)."""
    manifest = check_local(folder, pem)
    size = delta_tool.download_bytes(manifest["packs"])
    if size > budget_gb * 1e9 and not over_budget:
        raise Refused(f"publish.py: the delta is {size / 1e9:.2f} GB, over the {budget_gb:g} GB budget")
    held = lock(lock_path or os.path.join(paths.storage(), "release-delta", "publish.lock"))
    try:
        listing = remote.listing() if remote is not None else {}
        uploads, deletes = plan(manifest, listing)
        say(f"publish.py: release {manifest['release']} over base {manifest['base']}: {len(uploads)} chunks to upload "
            f"({sum(os.path.getsize(os.path.join(folder, n)) for n in uploads) / 1e6:.1f} MB), "
            f"{len(listing) - len(deletes)} already there, then the signature and the manifest, then {len(deletes)} "
            f"old objects deleted")
        if not apply:
            for name in deletes:
                say(f"  would delete {name}")
            say("publish.py: dry run, nothing changed (--apply to publish)")
            return uploads, deletes
        for name in uploads:
            remote.put(os.path.join(folder, name), name)
            say(f"  uploaded {name}")
        remote.put(os.path.join(folder, SIGNATURE), SIGNATURE)
        remote.put(os.path.join(folder, MANIFEST), MANIFEST)
        say(f"  switched: {MANIFEST} names release {manifest['release']}")
        for name in deletes:
            remote.delete(name)
            say(f"  deleted {name}")
        with open(os.path.join(folder, MANIFEST), "rb") as handle:
            local = handle.read()
        sources = [("the bucket", remote.read(MANIFEST), remote.read(SIGNATURE))]
        if url:
            sources.append((url, fetch_url(url.rstrip("/") + "/" + MANIFEST), fetch_url(url.rstrip("/") + "/" + SIGNATURE)))
        for where, body, signature in sources:
            if body != local:
                raise Refused(f"publish.py: the manifest read back from {where} is not the one published (a cache?)")
            read_back(body, signature, pem, where)
        after = remote.listing()
        missing = [c["file"] for c in delta_tool.chunks_of(manifest["packs"]) if c["file"] not in after]
        if missing:
            raise Refused(f"publish.py: after the publish the bucket lacks {', '.join(missing[:3])}")
        say(f"publish.py: published release {manifest['release']}; read back and verified")
        return uploads, deletes
    finally:
        held.close()


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("folder")
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--env", help="the credentials file (default <keep>/release-signing/r2.env)")
    parser.add_argument("--target", help="another rclone destination than the R2 bucket's delta/ (tests)")
    parser.add_argument("--url", help="the Worker's delta URL, to read the manifest back through it")
    parser.add_argument("--budget-gb", type=float, default=delta_tool.BUDGET_GB)
    parser.add_argument("--over-budget", action="store_true")
    args = parser.parse_args(argv)
    try:
        if args.target:
            remote = Remote(args.target)
        else:
            path = args.env or default_env()
            try:
                values = read_env(path)
            except Refused:
                if args.apply or args.env:
                    raise
                print(f"publish.py: no usable credentials at {path}: the bucket's listing is not read",
                      file=sys.stderr)
                values = None
            remote = Remote(f"{REMOTE}:{values['R2_BUCKET']}/{PREFIX}", rclone_env(values),
                            [values[k] for k in NEEDED]) if values else None
        publish(args.folder, remote, args.apply, url=args.url, budget_gb=args.budget_gb, over_budget=args.over_budget,
                say=lambda line: print(line, file=sys.stderr))
    except Refused as refused:
        print(refused.code, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

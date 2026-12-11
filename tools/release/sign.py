#!/usr/bin/env python3
"""Signs a release manifest for the launcher (FEAT.424 slice 3; the user, 2026-12-01: "Sign it").

    python3 tools/release/sign.py keygen [--key PATH]      a key pair: the private half to PATH, the public half added
                                                           to the trusted list in src/runtime/launcher/launcher_release_key.gd
    python3 tools/release/sign.py check-key [--key PATH]   exit 2 when the key cannot be used (missing, or inside a
                                                           repository's tree)
    python3 tools/release/sign.py sign MANIFEST [--key PATH]   writes MANIFEST.sig and checks it with the public half
    python3 tools/release/sign.py verify MANIFEST          checks MANIFEST.sig with the public half compiled in

The signature is detached (`manifest.json.sig` beside `manifest.json`): RSA PKCS#1 v1.5 over SHA-256 of the manifest's
bytes, as `openssl dgst -sha256 -sign` writes it and Godot's Crypto.verify reads it (LauncherSignature). The private key
lives in keep/ (`release-signing/manifest-key.pem`, or RELEASE_SIGNING_KEY / --key) and never in a repository: a key
path inside any git work tree is refused before anything is signed, and no command prints the key. openssl does the
work; nothing here reads the private key's bytes.

The launcher trusts a LIST of public keys (the user, 2026-12-01: change the key without being stuck): the signing key
(keep/release-signing/manifest-key.pem) and a spare (its private half only in the user's password storage since
2026-12-01, F15; its fingerprints in keep/release-signing/spare-fingerprints.txt). A manifest
is good when any trusted key verifies it. Rotation: when a key must be retired, sign with the spare and ship a launcher
whose list drops the old key and adds a new spare (keygen, then remove the old PEM from the list by hand).
"""
import argparse
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, ROOT)
from bake.shared import paths  # noqa: E402

PUBLIC_SCRIPT = os.path.join(ROOT, "src/runtime/launcher/launcher_release_key.gd")
KEY_IN_KEEP = os.path.join("release-signing", "manifest-key.pem")
BITS = 3072
SUFFIX = ".sig"


def default_key():
    return os.environ.get("RELEASE_SIGNING_KEY") or os.path.join(paths.keep(), KEY_IN_KEEP)


def repository_of(path):
    """The git work tree holding `path` (or the nearest folder of it that exists), else None."""
    folder = os.path.dirname(os.path.abspath(path))
    while folder and not os.path.isdir(folder):
        folder = os.path.dirname(folder)
    real, here = os.path.realpath(folder), os.path.realpath(ROOT)
    if real == here or real.startswith(here + os.sep):
        return here
    result = subprocess.run(["git", "-C", folder, "rev-parse", "--show-toplevel"], capture_output=True, text=True)
    return result.stdout.strip() if result.returncode == 0 and result.stdout.strip() else None


def key_problem(key, must_exist=True):
    """Why `key` cannot be used, or ""."""
    repository = repository_of(key)
    if repository:
        return f"the signing key {key} is inside the repository {repository}; keep it in keep/ (outside every repository)"
    if must_exist and not os.path.isfile(key):
        return f"no signing key at {key} (make one with `tools/release/sign.py keygen`, or set RELEASE_SIGNING_KEY)"
    return ""


def public_pems():
    """The public halves compiled into the launcher (its trusted list), in order."""
    if not os.path.exists(PUBLIC_SCRIPT):
        return []
    with open(PUBLIC_SCRIPT) as handle:
        return re.findall(r'"""(-----BEGIN PUBLIC KEY-----.*?-----END PUBLIC KEY-----\n?)"""', handle.read(), re.S)


def public_script(pems):
    listed = ",\n".join(f'\t"""{pem}"""' for pem in pems)
    return ("class_name LauncherReleaseKey\nextends RefCounted\n\n"
            "# The public halves the launcher trusts for the release manifests' signatures (FEAT.424 slice 3, ADR 0207),\n"
            "# compiled into launcher.pck: a manifest is good when any of them verifies it. Written by\n"
            "# `tools/release/sign.py keygen`; the private halves are in keep/release-signing/ on the machine that builds\n"
            "# releases (the signing key and a spare), never in a repository. Rotation: sign with the spare, then ship a\n"
            "# launcher whose list drops the retired key and adds a new spare.\n\n"
            f"const PEMS: Array[String] = [\n{listed},\n]\n")


def keygen(key):
    problem = key_problem(key, must_exist=False)
    if problem:
        raise SystemExit("sign.py: " + problem)
    if os.path.exists(key):
        raise SystemExit(f"sign.py: {key} is there already; a new key pair is a decision (every launcher changes)")
    os.makedirs(os.path.dirname(key), mode=0o700, exist_ok=True)
    old = os.umask(0o077)
    try:
        subprocess.run(["openssl", "genpkey", "-algorithm", "RSA", "-pkeyopt", f"rsa_keygen_bits:{BITS}", "-out", key],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    finally:
        os.umask(old)
    os.chmod(key, 0o600)
    pem = subprocess.run(["openssl", "pkey", "-in", key, "-pubout"], check=True, capture_output=True, text=True).stdout
    trusted = public_pems() + [pem]  # read before the file is opened for writing
    with open(PUBLIC_SCRIPT, "w") as handle:
        handle.write(public_script(trusted))
    print(f"sign.py: key pair made; private half {key}, public half added to {os.path.relpath(PUBLIC_SCRIPT, ROOT)}")


def verify(manifest, pem=None):
    """True when MANIFEST.sig is the signature of MANIFEST under `pem`, or by default under any public half the
    launcher trusts."""
    for each in [pem] if pem else public_pems():
        with tempfile.NamedTemporaryFile("w", suffix=".pem", delete=False) as handle:
            handle.write(each)
            public = handle.name
        try:
            result = subprocess.run(["openssl", "dgst", "-sha256", "-verify", public, "-signature", manifest + SUFFIX,
                                     manifest], capture_output=True)
            if result.returncode == 0:
                return True
        finally:
            os.unlink(public)
    return False


def sign(manifest, key, pem=None):
    problem = key_problem(key)
    if problem:
        raise SystemExit("sign.py: " + problem)
    subprocess.run(["openssl", "dgst", "-sha256", "-sign", key, "-out", manifest + SUFFIX, manifest], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if not verify(manifest, pem):
        os.unlink(manifest + SUFFIX)
        raise SystemExit(f"sign.py: the key {key} is not one the launcher trusts ({PUBLIC_SCRIPT})")


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("command", choices=["keygen", "check-key", "sign", "verify"])
    parser.add_argument("manifest", nargs="?")
    parser.add_argument("--key", default=None)
    args = parser.parse_args(argv)
    key = args.key or default_key()
    if args.command == "keygen":
        keygen(key)
    elif args.command == "check-key":
        problem = key_problem(key)
        if problem:
            print("sign.py: " + problem, file=sys.stderr)
            return 2
    elif not args.manifest:
        parser.error("name the manifest")
    elif args.command == "sign":
        sign(args.manifest, key)
        print(f"sign.py: signed {args.manifest}")
    elif not verify(args.manifest):
        print(f"sign.py: {args.manifest}{SUFFIX} is not a good signature", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

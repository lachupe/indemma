#!/usr/bin/env python3
"""Moves the `release` branch to a checked main commit and tags it (ADR 0217; the user, 2026-12-02: split main and
release "Otherwise we will continuously rebuild main daily 200 times").

    python3 tools/release/promote.py SHA vMAJOR.MINOR.PATCH [--allow-reds=TEST,...] [--untested] [--apply]

main is where every landing goes and builds nothing. `release` moves only here, fast-forward only, to a main commit whose
map-tier result is recorded (tools/gate_results.py, storage/gate-results/main/); a commit with reds needs them named
in --allow-reds, and they are written into the tag's message. The tag `v*` is what the release workflow
(.github/workflows/release.yml) builds and publishes from. Without --apply nothing is pushed: it prints what it would
do. Only the integrator (machine.conf ROLE=integrator) may --apply. Branch and tag go up in one atomic push.

--untested is the quick-fix release (the user, 2026-12-06: "Build tools for quick fixes release. Do a release without
the test."): no map-tier result is asked for, and the tag's message says the map tier was not run at this commit.
"""
import argparse
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import gate_results  # noqa: E402

VERSION = re.compile(r"^v\d+\.\d+\.\d+(-[0-9A-Za-z.]+)?$")
BRANCH = "release"


def git(*args, check=True):
    done = subprocess.run(["git", *args], capture_output=True, text=True)
    if check and done.returncode != 0:
        raise SystemExit(f"promote.py: git {' '.join(args)}: {done.stderr.strip()}")
    return done.stdout.strip()


def role():
    """ROLE as tools/machine.sh resolves it (environment, else machine.conf, else worker). Sourcing machine.sh exports
    only a few keys and never ROLE, so its --export lines are read (2026-12-05: promote refused on the integrator)."""
    done = subprocess.run(["bash", "tools/machine.sh", "--export"], capture_output=True, text=True)
    for line in done.stdout.splitlines():
        if line.startswith("ROLE="):
            return line.split("=", 1)[1].strip().strip("'\"") or "worker"
    return "worker"


UNTESTED = "Quick-fix release: the map tier was not run at this commit."


def problems(sha, version, reds, allowed, release_head, is_ancestor, ff, tag_exists, nested=(), untested=False):
    """What forbids the promotion (empty: it may go). `nested`: origin's branches under release/, which keep git from
    making the branch release itself (a ref cannot be both a file and a folder)."""
    found = []
    if nested:
        found.append(f"origin has branches under {BRANCH}/ ({', '.join(nested)}), so {BRANCH} cannot be made: rename or "
                     "delete them (a branch is never named release/...)")
    if not VERSION.match(version):
        found.append(f"{version} is not a version tag (vMAJOR.MINOR.PATCH)")
    if tag_exists:
        found.append(f"the tag {version} exists already")
    if not is_ancestor:
        found.append(f"{sha[:9]} is not on origin/main")
    if release_head and not ff:
        found.append(f"origin/{BRANCH} ({release_head[:9]}) is not an ancestor of {sha[:9]}: release only moves forward")
    if reds is None and not untested:
        found.append(f"no map-tier result is recorded for {sha[:9]} (tools/gate_results.py; run the map tier on it)")
    elif reds is not None:
        unnamed = sorted(set(reds) - set(allowed))
        if unnamed:
            found.append(f"{len(unnamed)} red tests not named in --allow-reds: {', '.join(unnamed)}")
    return found


def recorded_reds(sha):
    path, _ = gate_results.find_main(sha)
    if path is None:
        return None
    import json
    with open(path) as handle:
        return list(json.load(handle).get("reds", []))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("sha")
    parser.add_argument("version")
    parser.add_argument("--allow-reds", default="")
    parser.add_argument("--untested", action="store_true")
    parser.add_argument("--apply", action="store_true")
    args = parser.parse_args(argv)
    git("fetch", "-q", "origin")
    sha = git("rev-parse", "--verify", args.sha + "^{commit}")
    release_head = git("rev-parse", "--verify", "-q", f"origin/{BRANCH}", check=False)
    is_ancestor = subprocess.run(["git", "merge-base", "--is-ancestor", sha, "origin/main"]).returncode == 0
    ff = not release_head or subprocess.run(["git", "merge-base", "--is-ancestor", release_head, sha]).returncode == 0
    tag_exists = bool(git("ls-remote", "--tags", "origin", f"refs/tags/{args.version}", check=False))
    reds = None if args.untested else recorded_reds(sha)
    allowed = [name.strip() for name in args.allow_reds.split(",") if name.strip()]
    nested = [line.split("refs/heads/", 1)[1] for line in
              git("ls-remote", "--heads", "origin", f"refs/heads/{BRANCH}/*", check=False).splitlines() if line]
    found = problems(sha, args.version, reds, allowed, release_head, is_ancestor, ff, tag_exists, nested,
                     args.untested)
    if found:
        for line in found:
            print(f"promote.py: refused: {line}", file=sys.stderr)
        return 1
    message = f"Indemma {args.version} from main {sha[:9]}"
    if args.untested:
        message += "\n\n" + UNTESTED
    elif reds:
        message += "\n\nKnown reds of the map tier at this commit: " + ", ".join(sorted(reds))
    print(f"promote.py: {BRANCH} {release_head[:9] or '(new)'} -> {sha[:9]}, tag {args.version}")
    if not args.apply:
        print("promote.py: dry run (nothing pushed); --apply pushes branch and tag together")
        return 0
    if role() != "integrator":
        print("promote.py: refused: only the integrator (machine.conf ROLE=integrator) pushes release", file=sys.stderr)
        return 1
    git("tag", "-a", args.version, sha, "-m", message)
    try:
        git("push", "--atomic", "origin", f"{sha}:refs/heads/{BRANCH}", f"refs/tags/{args.version}")
    except SystemExit:
        git("tag", "-d", args.version, check=False)
        raise
    print(f"promote.py: pushed {BRANCH} and {args.version}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""The release set (FEAT.440 step 2, ADR 0193, ADR 0196): which files of the library's store packs a release holds.

The library is the store's packs (indemma-store packs/<pack>/, each version named by its manifest in data/store.json). The
release set is a committed list in Indemma's git, data/release/<pack>.txt: one file per line, its path relative to the
pack's folder, `#` comments. A listed file brings along its Godot sidecar (`<file>.import`) and the README, licence,
credits and .gdignore of every folder above it in the pack. The world pack (data/world) has no list: a release holds
the whole bake.

A checkout is a release checkout (the default) or a library checkout. tools/store.sh pull puts only the release set in a
release checkout's pack folders and takes away the other pack files the library holds unchanged, so a file the game
needs but nobody released is missing in every play and test there; `tools/asset_census.py check` names it. A library
checkout (model makers, the census over everything) holds every file of each pack.

    tools/release_set.py mode [release|library]   this checkout's kind (no word: print it); pull --library sets it too
    tools/release_set.py list [PACK]              the release set's files (sidecars and licences included), one a line
    tools/release_set.py counts                   per pack 'NAME FOLDER FILES': how many files this checkout's kind holds
                                                  (tools/worktree_setup.sh's readiness); data/store.json's count without a store
"""
from __future__ import annotations

import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
RELEASE_DIR = "data/release"
MODES = ("release", "library")
MODE_FILE = "store-set"          # in the checkout's own git dir (a worktree's own, not the common one)
SIDECAR = ".import"
# A README, licence, credit or notice, or a .gdignore: goes with its folder (tools/asset_census.py reports them so too).
LICENCE = re.compile(r"^(readme|licen[cs]e|copying|credits?|attribution|notice|audit)([._-].*)?$|\.md$|^\.gdignore$|^\.gitignore$",
                     re.IGNORECASE)
DOCUMENT_EXTS = ("", ".txt", ".md", ".pdf", ".html", ".rst")  # a licence is a document: Notice_Board.glb is a model (finding 7)
HEADER = ("# The release set of pack {pack} (FEAT.440, ADR 0196): files of the library pack that a release holds, one a\n"
          "# line, relative to {folder}/. Their .import and the folders' READMEs and licences go with them.\n"
          "# Add, reserve or retire through tools/assets.py; `# reserved: purpose` keeps a file for a named use not yet\n"
          "# drawn. tools/asset_census.py check fails on a used file missing here.\n")


def is_licence(path):
    base = os.path.basename(path)
    if not LICENCE.search(base):
        return False
    return base.lower().endswith(".md") or base.startswith(".g") or os.path.splitext(base)[1].lower() in DOCUMENT_EXTS


# --- the checkout's kind -----------------------------------------------------------------------------------------------

def git_dir(root=ROOT):
    try:
        out = subprocess.run(["git", "-C", root, "rev-parse", "--absolute-git-dir"], capture_output=True, text=True,
                             check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return None
    return out or None


def mode(root=ROOT):
    """'release' (the default) or 'library'. MUME_STORE_SET overrides (a scratch tree, a test)."""
    forced = os.environ.get("MUME_STORE_SET")
    if forced in MODES:
        return forced
    d = git_dir(root)
    if d:
        try:
            with open(os.path.join(d, MODE_FILE)) as handle:
                word = handle.read().strip()
            if word in MODES:
                return word
        except OSError:
            pass
    return "release"


def set_mode(root, word):
    if word not in MODES:
        raise ValueError("a checkout is %s, not %r" % (" or ".join(MODES), word))
    d = git_dir(root)
    if not d:
        raise ValueError("%s is not a git checkout" % root)
    with open(os.path.join(d, MODE_FILE), "w") as handle:
        handle.write(word + "\n")


# --- the lists ----------------------------------------------------------------------------------------------------------

def list_file(root, pack):
    return os.path.join(root, RELEASE_DIR, pack + ".txt")


def has_lists(root=ROOT):
    return os.path.isdir(os.path.join(root, RELEASE_DIR))


def listed(root, pack):
    """The listed paths of `pack` (relative to its folder), or None when the pack has no list (then a release holds
    it whole: the world pack, or a checkout from before the split)."""
    try:
        with open(list_file(root, pack)) as handle:
            lines = handle.read().splitlines()
    except OSError:
        return None
    return {s for s in (line.split("#", 1)[0].strip() for line in lines) if s}


RESERVED = "reserved:"


def reservations(root, pack):
    """{path: purpose} of the pack's listed files that are reserved: kept in the release for a named use not yet drawn
    (`path  # reserved: the warrens reshaping (FEAT.242)`). tools/assets.py retire refuses them; the census check does
    not offer them as retire candidates."""
    out = {}
    try:
        with open(list_file(root, pack)) as handle:
            lines = handle.read().splitlines()
    except OSError:
        return out
    for line in lines:
        path, _, note = line.partition("#")
        note = note.strip()
        if path.strip() and note.startswith(RESERVED):
            out[path.strip()] = note[len(RESERVED):].strip()
    return out


def write(root, pack, folder, paths, reserved=None):
    """Write the pack's list: `paths`, each keeping its reservation unless `reserved` ({path: purpose, or None to drop it})
    says otherwise."""
    marks = reservations(root, pack)
    for p, why in (reserved or {}).items():
        if why: marks[p] = why
        else: marks.pop(p, None)
    os.makedirs(os.path.join(root, RELEASE_DIR), exist_ok=True)
    part = list_file(root, pack) + ".%d.part" % os.getpid()
    with open(part, "w") as handle:
        handle.write(HEADER.format(pack=pack, folder=folder))
        for p in sorted(set(paths)):
            handle.write(p + ("  # %s %s" % (RESERVED, marks[p]) if p in marks else "") + "\n")
    os.replace(part, list_file(root, pack))


def members(names, chosen):
    """Of the pack's file names `names` (relative to its folder), those a release holds when `chosen` is listed: the
    listed ones, their sidecars, and the licences of the folders above a listed file."""
    names = set(names)
    out = {p for p in chosen if p in names}
    folders = set()
    for p in out:
        parts = p.split("/")[:-1]
        for i in range(len(parts) + 1):
            folders.add("/".join(parts[:i]))
    for p in names:
        if p in out:
            continue
        if p.endswith(SIDECAR) and p[: -len(SIDECAR)] in out:
            out.add(p)
        elif is_licence(p) and os.path.dirname(p) in folders:
            out.add(p)
    return out


def allowed(root, pack, names):
    """The files of pack `pack` (names relative to its folder) a checkout of this kind holds: all of them in a library
    checkout, for the world pack and for a pack with no list; else members()."""
    if pack == "world" or mode(root) == "library":
        return set(names)
    chosen = listed(root, pack)
    return set(names) if chosen is None else members(names, chosen)


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    if not argv or argv[0] not in ("mode", "list", "counts"):
        print(__doc__.strip().split("\n\n")[-1])
        return 5
    if argv[0] == "mode":
        if len(argv) > 1:
            set_mode(ROOT, argv[1])
        print(mode(ROOT))
        return 0
    sys.path[:0] = [HERE]
    import store_check
    record = store_check.load_record(ROOT) or {}
    repo = store_check.store_paths.store_repo()
    for name, e in sorted(record.get("packs", {}).items()):
        if name == "world" or (len(argv) > 1 and name != argv[1]):
            continue
        if argv[0] == "counts":
            files = store_check.manifest_of(repo, e) if os.path.isdir(repo) else None
            print(name, e["folder"], e["files"] if files is None else len(allowed(ROOT, name, files)))
            continue
        files = store_check.manifest_of(repo, e) or {}
        chosen = listed(ROOT, name)
        for p in sorted(set(files) if chosen is None else members(files, chosen)):
            print("%s/%s" % (e["folder"], p))
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""One asset lifecycle (FEAT.440 step 3, ADR 0197): find, request, install, add, retire, and what is in the release, over the
records that exist (no list of its own). Generating is tools/meshy/meshy.py, tools/tripo/tripo.py and the picture batches.

    tools/assets.py find WORDS... [--culture=C] [--deep] [--sheet=OUT.jpg]
                                                     what exists already (reuse first): installed pieces (tools/asset_find.py,
                                                     its options), then the library's files (released or library only),
                                                     thing records, request rows and Meshy jobs in keep/
    tools/assets.py request THING --for=PLACE --ticket=TICKET [--importance=P2] [--class=prop] [--anyway]
                                                     allocate: find first (the thing id's words); with no match (or
                                                     --anyway) one row, status `requested`, in docs/model-requests.md
                                                     (skill indemma-request-model)
    tools/assets.py install CATALOGUE [install.py options]
                                                     tools/meshy_kit/install.py, then every installed item that names a use
                                                     (`target` other than {"none": ...}) goes into the release set
    tools/assets.py add PATH...                      check files of the library out into the release set (data/release/)
    tools/assets.py reserve PATH|FOLDER... --for=PURPOSE
                                                     keep files in the release for a named use not yet drawn (a ticket,
                                                     a reshaping): they go into the release set marked `# reserved:`
    tools/assets.py unreserve PATH|FOLDER...         drop the mark (the files stay released)
    tools/assets.py reserved                         every reservation, by purpose
    tools/assets.py retire PATH|FOLDER... [--force]  take files out of the release set; they stay in the library and keep/.
                                                     Refused while the census finds them used or they are reserved
                                                     (--force: anyway)
    tools/assets.py release [--pack=P] [--json]      what the release holds: per pack files and MB, by licence, and every
                                                     file whose licence forbids redistributing it (closed: inside our packs only)

PATH is a checkout path (assets/props/kit/Rock.glb) or a res:// path. The library is the store's packs; the release set is
data/release/<pack>.txt (tools/release_set.py, ADR 0196). After add, install or retire: commit data/release/, run
`tools/store.sh pull --local` (a release checkout then holds exactly the new set) and `tools/store.sh push` for new files.
"""
from __future__ import annotations

import argparse
import collections
import fnmatch
import glob
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
import release_set  # noqa: E402
import store_check  # noqa: E402
from bake.shared import paths  # noqa: E402

PIECES = "data/props/imported_pieces.json"
REQUESTS = "docs/model-requests.md"
THINGS = "data/things"
PROVENANCE = "data/asset-provenance.json"
INSTALL = os.path.join(HERE, "meshy_kit", "install.py")


def load_text(path):
    with open(path) as handle:
        return handle.read()


def load_json(path):
    with open(path) as handle:
        return json.load(handle)


# --- the library and the release set -----------------------------------------------------------------------------------

def library(root=ROOT):
    """{pack: (folder, {path in the folder: bytes})} of the library as data/store.json names it (the world pack apart);
    without a store checkout, this checkout's pack folders."""
    record, repo = store_check.load_record(root) or {}, paths.store_repo()
    out = {}
    for name, folder, _names in store_check.PACKS:
        if name == "world":
            continue
        e = record.get("packs", {}).get(name)
        files = store_check.manifest_of(repo, e) if e and os.path.isdir(repo) else None
        if files is None:
            files = {p: {"bytes": os.path.getsize(os.path.join(root, c))}
                     for p, c in store_check.pack_files(root, name).items()}
        out[name] = (folder, {p: v["bytes"] for p, v in files.items()})
    return out


def split_path(path, lib):
    """(pack, path in its folder) of a checkout or res:// path, or None."""
    rel = path[len("res://"):] if path.startswith("res://") else path
    rel = os.path.normpath(rel).replace(os.sep, "/")
    for name, (folder, _files) in lib.items():
        if rel.startswith(folder + "/"):
            return name, rel[len(folder) + 1:]
    return None


def released(root, lib):
    """{pack: set of paths in the folder} a release holds (listed files, sidecars, licences); a pack with no list whole."""
    out = {}
    for name, (_folder, files) in lib.items():
        chosen = release_set.listed(root, name)
        out[name] = set(files) if chosen is None else release_set.members(files, chosen)
    return out


def change_set(root, lib, paths_, add):
    """Add or take out PATHS (checkout or res:// paths) of the release set. Returns {pack: [paths changed]}; raises
    ValueError naming a path outside every pack or (add) not in the library."""
    by_pack = collections.defaultdict(set)
    for p in paths_:
        hit = split_path(p, lib)
        if hit is None:
            raise ValueError("%s is in no store pack (%s)" % (p, ", ".join(f for f, _ in lib.values())))
        name, inner = hit
        if add and inner not in lib[name][1]:
            raise ValueError("%s is not in the library's pack %s: install it and tools/store.sh push first" % (p, name))
        by_pack[name].add(inner)
    changed = {}
    for name, wanted in sorted(by_pack.items()):
        folder, files = lib[name]
        chosen = release_set.listed(root, name)
        if chosen is None and add:
            # A pack without a list ships whole; adding the first file would turn the release into that one file and the
            # next pull would take the rest away (FEAT.440 review, finding 9).
            raise ValueError("pack %s has no release list (%s/%s.txt): it ships whole, and a first `add` would cut it to the "
                             "added files; write the list first (every file that is released today)" % (
                                 name, release_set.RELEASE_DIR, name))
        if chosen is None:
            chosen = set(files)
        new = (chosen | wanted) if add else (chosen - wanted)
        if new != chosen:
            release_set.write(root, name, folder, new)
            changed[name] = sorted(new ^ chosen)
    return changed


def expand(paths_, lib):
    """Checkout paths with each FOLDER (a path that is no file of the library) replaced by the library files under it,
    sidecars and licences left to follow."""
    out = []
    for p in paths_:
        hit = split_path(p, lib)
        if hit and hit[1] not in lib[hit[0]][1]:
            folder, files = lib[hit[0]]
            inner = hit[1].rstrip("/") + "/"
            found = [folder + "/" + f for f in sorted(files) if f.startswith(inner) and not f.endswith(".import")
                     and not release_set.is_licence(f)]
            if found:
                out += found
                continue
        out.append(p)
    return out


def mark(root, lib, paths_, purpose):
    """Reserve (purpose) or unreserve (None) PATHS: reserving also lists them. Returns {pack: count}."""
    by_pack = collections.defaultdict(set)
    for p in paths_:
        hit = split_path(p, lib)
        if hit is None or hit[1] not in lib[hit[0]][1]:
            raise ValueError("%s is not a file of the library's packs" % p)
        by_pack[hit[0]].add(hit[1])
    done = {}
    for name, inner in sorted(by_pack.items()):
        folder, files = lib[name]
        chosen = release_set.listed(root, name)
        chosen = set(files) if chosen is None else chosen
        release_set.write(root, name, folder, chosen | inner if purpose else chosen,
                          {p: purpose for p in inner})
        done[name] = len(inner)
    return done


def all_reservations(root, lib):
    out = collections.defaultdict(list)
    for name, (folder, _files) in sorted(lib.items()):
        for p, why in sorted(release_set.reservations(root, name).items()):
            out[why].append(folder + "/" + p)
    return out


# --- request -----------------------------------------------------------------------------------------------------------

def request_row(root, thing, place, ticket, importance="P2", klass="prop"):
    """Append one row, status `requested`, to the request table of docs/model-requests.md. Refuses a thing id that has
    a row already."""
    path = os.path.join(root, REQUESTS)
    with open(path) as handle:
        lines = handle.read().split("\n")
    rows = [i for i, l in enumerate(lines) if l.startswith("| `")]
    if any(lines[i].startswith("| `%s`" % thing) for i in rows):
        raise ValueError("%s has a row already: link it, add your place to its For cell" % thing)
    if not rows:
        raise ValueError("no request table in %s" % REQUESTS)
    cell = lambda t: str(t).replace("|", "/")  # noqa: E731
    row = "| `%s` | %s | %s | %s | requested | | %s |" % (cell(thing), cell(place), cell(ticket), cell(importance), cell(klass))
    lines.insert(rows[-1] + 1, row)
    with open(path, "w") as handle:
        handle.write("\n".join(lines))
    return row


# --- find --------------------------------------------------------------------------------------------------------------

def words_match(text, words):
    low = text.lower()
    return all(w in low for w in words)


def find(root, words, lib=None, keep=None):
    """{section: [lines]} of what matches every word (case-insensitive)."""
    words = [w.lower() for w in words]
    lib = lib if lib is not None else library(root)
    held = released(root, lib)
    out = collections.OrderedDict((k, []) for k in ("files", "things", "requests", "keep"))
    for name, (folder, files) in sorted(lib.items()):
        marks = release_set.reservations(root, name)
        for inner, size in sorted(files.items()):
            if inner.endswith(".import") or release_set.is_licence(inner):
                continue
            if words_match(folder + "/" + inner, words):
                state = "released" if inner in held[name] else "library only"
                if inner in marks:
                    state += ", reserved: " + marks[inner]
                out["files"].append("%s/%s  %.1f MB  (%s)" % (folder, inner, size / 1e6, state))
    for f in sorted(glob.glob(os.path.join(root, THINGS, "*", "*.json"))):
        rel = os.path.relpath(f, root)
        try:
            d = load_json(f)
        except (OSError, ValueError):
            continue
        text = " ".join([rel, str(d.get("id", "")), " ".join(map(str, d.get("aliases", []) or [])),
                         json.dumps(d.get("subject", ""))])
        if words_match(text, words):
            out["things"].append("%s  status %s, %d models" % (rel, d.get("status", "?"), len(d.get("models", []) or [])))
    try:
        with open(os.path.join(root, REQUESTS)) as handle:
            rows = [l for l in handle.read().splitlines() if l.startswith("| `")]
    except OSError:
        rows = []
    for l in rows:
        if words_match(l, words):
            cells = [c.strip() for c in l.strip("|").split("|")]
            out["requests"].append("%s  %s  status: %s" % (cells[0], cells[1][:70], cells[4] if len(cells) > 4 else "?"))
    keep = keep if keep is not None else paths.store("meshy")
    if keep and os.path.isdir(keep):
        for d in sorted(os.listdir(keep)):
            if words_match(d, words) and os.path.isdir(os.path.join(keep, d)):
                out["keep"].append(os.path.join(keep, d))
    return out


def show_find(found, limit=25):
    for section, lines in found.items():
        if not lines:
            continue
        print("%s (%d):" % (section, len(lines)))
        for l in lines[:limit]:
            print("  " + l)
        if len(lines) > limit:
            print("  ... and %d more" % (len(lines) - limit))


# --- install -----------------------------------------------------------------------------------------------------------

def used_items(catalogue):
    """The piece keys (piece_prefix + piece) of a catalogue's items that name a use: a `target` other than {"none": ...},
    or a place in `assign` (a kind target). install.py refuses an item with neither."""
    d = load_json(catalogue)
    assigned = set()
    for block in (d.get("assign") or {}).values():
        for piece in (block or {}).get("pieces", []) if isinstance(block, dict) else []:
            assigned.update(str(n) for n in ([piece["item"]] if "item" in piece else piece.get("items", [])))
    keys = []
    for number, item in (d.get("items") or {}).items():
        target = item.get("target")
        if target is None and str(number) not in assigned:
            continue
        if isinstance(target, dict) and set(target) == {"none"}:
            continue
        if item.get("piece"):
            keys.append(d.get("piece_prefix", "") + item["piece"])
    return keys


def install(root, catalogue, extra):
    code = subprocess.call([sys.executable, INSTALL, catalogue] + extra, cwd=root)
    if code != 0:
        return code
    pieces = load_json(os.path.join(root, PIECES))["pieces"]
    paths_ = [pieces[k]["path"] for k in used_items(catalogue) if k in pieces]
    if not paths_:
        print("assets install: no installed item of %s names a use: nothing goes into the release set" % catalogue)
        return 0
    lib = library(root)
    for name, (folder, files) in lib.items():     # the new files are in this checkout, not yet in the library's manifest
        for p, c in store_check.pack_files(root, name).items():
            files.setdefault(p, os.path.getsize(os.path.join(root, c)))
    changed = change_set(root, lib, paths_, add=True)
    for name, ps in changed.items():
        print("release set %s: +%d (%s)" % (name, len(ps), ", ".join(ps[:4])))
    print("then: tools/store.sh push --only=%s, commit data/release/ with the catalogue" % ",".join(sorted(changed) or ["props"]))
    return 0


# --- what is in the release --------------------------------------------------------------------------------------------

def provenance_rows(root):
    try:
        return [r for r in load_json(os.path.join(root, PROVENANCE))["packs"] if r.get("imported")]
    except (OSError, ValueError, KeyError):
        return []


# A pack folder's README, notes and pages: in the release set (they go with the folder) but never in a pack
# (the packer's NOT_EXPORTED), so they need no licence row of their own.
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "release"))
from packer import NOT_EXPORTED as NOT_SHIPPED  # noqa: E402


def release_report(root, lib=None, only=""):
    """{"packs": {pack: {files, bytes, library_files, library_bytes}}, "licences": {licence: bytes}, "closed": [paths]}."""
    lib = lib if lib is not None else library(root)
    held = released(root, lib)
    rows = sorted(provenance_rows(root), key=lambda r: -len(r["imported"]))
    packs, licences, closed = {}, collections.Counter(), []
    for name, (folder, files) in sorted(lib.items()):
        if only and name != only:
            continue
        mine = held[name]
        packs[name] = {"files": len(mine), "bytes": sum(files[p] for p in mine),
                       "library_files": len(files), "library_bytes": sum(files.values())}
        for p in mine:
            rel = folder + "/" + p
            row = next((r for r in rows if rel.startswith(r["imported"].rstrip("/") + "/")
                        or fnmatch.fnmatch(rel, r["imported"].rstrip("/") + "/*")), None)
            licence = (row or {}).get("license", "no provenance row")
            if row is None and rel.endswith(NOT_SHIPPED):
                licence = "not shipped (a document the packer leaves out)"
            licences[re.split(r"[ (:;,]", licence, maxsplit=1)[0] if row else licence] += files[p]
            if row and row.get("redistribution_allowed") is False:
                closed.append(rel)
    return {"packs": packs, "licences": dict(licences), "closed": sorted(closed)}


def show_release(rep):
    print("%-18s %8s %9s   %8s %9s" % ("pack", "files", "MB", "library", "MB"))
    for name, p in rep["packs"].items():
        print("%-18s %8d %9.1f   %8d %9.1f" % (name, p["files"], p["bytes"] / 1e6, p["library_files"], p["library_bytes"] / 1e6))
    tf, tb = sum(p["files"] for p in rep["packs"].values()), sum(p["bytes"] for p in rep["packs"].values())
    lf, lb = sum(p["library_files"] for p in rep["packs"].values()), sum(p["library_bytes"] for p in rep["packs"].values())
    print("%-18s %8d %9.1f   %8d %9.1f" % ("total", tf, tb / 1e6, lf, lb / 1e6))
    print("by licence (MB, the first word):")
    for lic, b in sorted(rep["licences"].items(), key=lambda kv: -kv[1]):
        print("  %9.1f  %s" % (b / 1e6, lic))
    if rep["closed"]:
        print("closed (redistribution not allowed: shipped only inside our packs, never as files): %d files, e.g. %s"
              % (len(rep["closed"]), ", ".join(rep["closed"][:3])))


# --- main --------------------------------------------------------------------------------------------------------------

def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    if argv and argv[0] == "install":
        if len(argv) < 2:
            print("tools/assets.py install CATALOGUE [install.py options]", file=sys.stderr)
            return 5
        return install(ROOT, argv[1], argv[2:])
    ap = argparse.ArgumentParser(prog="tools/assets.py", description=__doc__.split("\n")[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("find")
    s.add_argument("words", nargs="+")
    s.add_argument("--culture", default="")
    s.add_argument("--deep", action="store_true")
    s.add_argument("--sheet", default="")
    s = sub.add_parser("request")
    s.add_argument("thing")
    s.add_argument("--for", dest="place", required=True)
    s.add_argument("--ticket", required=True)
    s.add_argument("--importance", default="P2")
    s.add_argument("--class", dest="klass", default="prop")
    s.add_argument("--anyway", action="store_true")
    s = sub.add_parser("add")
    s.add_argument("paths", nargs="+")
    s = sub.add_parser("reserve")
    s.add_argument("paths", nargs="+")
    s.add_argument("--for", dest="purpose", required=True)
    s = sub.add_parser("unreserve")
    s.add_argument("paths", nargs="+")
    sub.add_parser("reserved")
    s = sub.add_parser("retire")
    s.add_argument("paths", nargs="+")
    s.add_argument("--force", action="store_true")
    s = sub.add_parser("release")
    s.add_argument("--pack", default="")
    s.add_argument("--json", action="store_true")
    a = ap.parse_args(argv)
    if a.cmd == "find":
        import asset_find                         # the installed pieces: one search, the curator's (skill indemma-curate-rooms)
        print("pieces:")
        asset_find.main(a.words + (["--culture", a.culture] if a.culture else []) + (["--deep"] if a.deep else [])
                        + (["--sheet", a.sheet] if a.sheet else []))
        found = find(ROOT, a.words)
        show_find(found)
        if not any(found.values()):
            print("nothing matches %s" % " ".join(a.words))
        return 0
    if a.cmd == "request":
        words = [w for w in re.split(r"[:\-_ ]+", a.thing.split(":", 1)[-1]) if len(w) > 2]
        found = find(ROOT, words)
        if any(found.values()) and not a.anyway:
            show_find(found)
            print("assets request: reuse first: the above match %s. Use one, or --anyway for a new row." % " ".join(words))
            return 1
        try:
            row = request_row(ROOT, a.thing, a.place, a.ticket, a.importance, a.klass)
        except ValueError as e:
            print("assets request: %s" % e, file=sys.stderr)
            return 1
        print("requested: %s\nthen: commit %s; the maker takes it from there (skill indemma-create-models)" % (row, REQUESTS))
        return 0
    lib = library(ROOT)
    if a.cmd in ("reserve", "unreserve", "retire"):
        a.paths = expand(a.paths, lib)
    if a.cmd in ("reserve", "unreserve"):
        try:
            done = mark(ROOT, lib, a.paths, a.purpose if a.cmd == "reserve" else None)
        except ValueError as e:
            print("assets %s: %s" % (a.cmd, e), file=sys.stderr)
            return 1
        for name, n in done.items():
            print("%s %d files of %s%s" % (a.cmd + "d", n, name, " for: " + a.purpose if a.cmd == "reserve" else ""))
        print("then: commit data/release/; tools/store.sh pull --local brings reserved files here")
        return 0
    if a.cmd == "reserved":
        for why, ps in sorted(all_reservations(ROOT, lib).items()):
            print("%s (%d): %s" % (why, len(ps), ", ".join(ps[:6]) + (" ..." if len(ps) > 6 else "")))
        return 0
    if a.cmd == "add":
        try:
            changed = change_set(ROOT, lib, a.paths, add=True)
        except ValueError as e:
            print("assets add: %s" % e, file=sys.stderr)
            return 1
        for name, ps in changed.items():
            print("release set %s: +%d (%s)" % (name, len(ps), ", ".join(ps[:4])))
        print("then: commit data/release/; tools/store.sh pull --local brings them here" if changed else "already released")
        return 0
    if a.cmd == "retire":
        # One normal form for every guard below (finding 8): ./assets/x, assets//x, an absolute path and res://assets/x are
        # the same file; the reserved and used checks compare these, as change_set does.
        def normal(p):
            hit = split_path(os.path.relpath(p, ROOT) if os.path.isabs(p) else p, lib)
            return "%s/%s" % (lib[hit[0]][0], hit[1]) if hit else p
        a.paths = [normal(p) for p in a.paths]
        held = {f: why for why, ps in all_reservations(ROOT, lib).items() for f in ps}
        kept = [p for p in a.paths if (p[6:] if p.startswith("res://") else p) in held]
        if kept and not a.force:
            print("assets retire: reserved (%s): %s; unreserve first, or --force" % (
                "; ".join(sorted({held[p[6:] if p.startswith("res://") else p] for p in kept})), ", ".join(kept[:5])),
                file=sys.stderr)
            return 1
        if not a.force:
            import asset_census
            census = asset_census.load_census("")    # tools/asset_census.py build first (exit 2 without one)
            used = [p for p in a.paths if (census.get(p[6:] if p.startswith("res://") else p) or {}).get("status") == "used"]
            if used:
                print("assets retire: still used (tools/asset_census.py why PATH says by what; --force retires anyway, and the "
                      "gate then fails): %s" % ", ".join(used), file=sys.stderr)
                return 1
        try:
            changed = change_set(ROOT, lib, a.paths, add=False)
        except ValueError as e:
            print("assets retire: %s" % e, file=sys.stderr)
            return 1
        for name, ps in changed.items():
            print("release set %s: -%d (%s); they stay in the library" % (name, len(ps), ", ".join(ps[:4])))
        print("then: commit data/release/; tools/store.sh pull --local takes them away here" if changed else "not released")
        return 0
    rep = release_report(ROOT, lib, a.pack)
    if a.json:
        print(json.dumps(rep, indent=1))
    else:
        show_release(rep)
    return 0


if __name__ == "__main__":
    sys.exit(main())

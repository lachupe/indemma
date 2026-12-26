#!/usr/bin/env python3
"""Every model name the hand layers and the rules use, resolved: does it name a thing that exists? REPORT ONLY, stdlib only.

    python3 tools/asset_names.py [--limit=20]

Exit 0 always. The user has not decided whether these counts become ceilings that fail a gate (asset-management review, step 1:
docs/tasks/review/asset-management-2026-11-28.md); until then the tool only prints, and no test pins today's counts.

Three spellings name one model: a piece key (the file stem, data/props/imported_pieces.json), a res:// glb path, and a thing id (`building:x`,
data/things/building/x.json). Sources and what each name must resolve to:

  layout_hand.json        every res://...glb string (the `model` of a space or portal, stairwell_model, way_models...) -> an imported piece's path
                          (else "not a piece": a town-pack or house glb that is no catalogued piece; "missing" when assets/ holds the pack but not the file)
  gems_hand.json          `piece` / parts[].piece keys -> imported_pieces or NatureKit.PIECES; `model` `building:` ids -> a data/things record
  house_waves.json        rows' `model` res:// paths, as for layout_hand
  house_census.json       the census's `house_model` / `model` res:// paths (FIX.797 H1), as for layout_hand
  props/rules.json        kinds[*].pieces[].piece and .any[] keys -> imported_pieces or NatureKit.PIECES (src/runtime/rooms/nature_kit.gd)
  room-kinds.md           backticked snake_case tokens whose first segment starts a piece key -> imported_pieces or NatureKit.PIECES

Counts the review names: installed pieces named nowhere in the repo's text files (outside the catalogues that list every piece), glbs under
assets/props that are no piece (when the assets are pulled), requests marked "requested" whose thing is already installed, and request ids that
appear twice in docs/model-requests.md.
"""
from __future__ import annotations

import argparse
import collections
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT]
FAMILIES = ("mob", "item", "prop", "building", "module", "character", "creature")
KEY = re.compile(r"`([a-z][a-z0-9]*(?:_[a-z0-9]+)+)`")
TOKEN = re.compile(r"[A-Za-z0-9_]+")
# Where a piece's name does not count as use: the lists that carry every piece (a piece named only there is named nowhere).
NOT_USE = ("data/props/imported_pieces.json", "data/props/meshy_kits/", "data/asset-provenance.json")
TEXT_SUFFIX = (".py", ".gd", ".json", ".md", ".sh", ".tscn", ".tres", ".cfg", ".txt", ".jsonl")
BIG = 6_000_000


def load(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def stem_key(path):
    """The piece key of a glb: the lower-cased file stem."""
    return os.path.splitext(os.path.basename(path))[0].lower()


def nature_keys(root):
    """The piece keys of NatureKit.PIECES (GDScript), read as text."""
    path = os.path.join(root, "src", "runtime", "rooms", "nature_kit.gd")
    if not os.path.exists(path):
        return set()
    keys, inside = set(), False
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            if line.startswith("const PIECES"):
                inside = True
            elif inside and line.startswith("}"):
                break
            elif inside:
                found = re.match(r'\t"([a-z0-9_]+)":\s*\{', line)
                if found:
                    keys.add(found.group(1))
    return keys


def res_strings(node):
    """Every res://...glb string in a JSON value."""
    if isinstance(node, str):
        return [node] if node.startswith("res://") and node.lower().endswith(".glb") else []
    if isinstance(node, dict):
        return [s for v in node.values() for s in res_strings(v)]
    if isinstance(node, list):
        return [s for v in node for s in res_strings(v)]
    return []


def resolve_path(res, by_path, root, have_assets):
    """'piece', 'not a piece' or 'missing' for a res:// glb path."""
    if res in by_path:
        return "piece"
    if have_assets and os.path.isdir(os.path.join(root, "assets", "props", res.split("/")[3] if res.count("/") > 3 else "")):
        return "not a piece" if os.path.exists(os.path.join(root, res[len("res://"):])) else "missing"
    return "not a piece"


def resolve_key(key, pieces, nature):
    return key in pieces or key in nature


def resolve_thing(thing_id, root):
    family, _, name = thing_id.partition(":")
    return family in FAMILIES and os.path.exists(os.path.join(root, "data", "things", family, name + ".json"))


def hand_names(root, pieces, nature):
    """{source: {'total': n, 'unresolved': [names]}} for the hand layers and the rules."""
    by_path = {p["path"] for p in pieces.values() if isinstance(p, dict) and p.get("path")}
    have_assets = os.path.isdir(os.path.join(root, "assets", "props"))
    out = {}

    def add(source, names, ok):
        bad = sorted({n for n in names if not ok(n)})
        out[source] = {"total": len(names), "distinct": len(set(names)), "unresolved": bad}

    def paths_of(source, paths):
        results = {p: resolve_path(p, by_path, root, have_assets) for p in set(paths)}
        bad = sorted(p + (" (missing glb)" if r == "missing" else "") for p, r in results.items() if r != "piece")
        out[source] = {"total": len(paths), "distinct": len(results), "unresolved": bad,
                       "note": "%d resolve to a piece, %d are no piece" % (sum(r == "piece" for r in results.values()), len(bad))}

    layout = os.path.join(root, "data", "overlays", "layout_hand.json")
    if os.path.exists(layout):
        paths_of("layout_hand.json res:// paths", res_strings(load(layout)))
    census = os.path.join(root, "data", "overlays", "house_census.json")      # FIX.797 H1: the models a rule chose, under the hand layer
    if os.path.exists(census):
        paths_of("house_census.json res:// paths", res_strings(load(census)))
    from bake.inputs import hand_layers       # the one reader of the hand layers (BAKE.8)
    from bake.shared import hand_layer_files       # the one reader of the hand layers (BAKE.8)
    gems = os.path.join(root, "data", "overlays", os.path.basename(hand_layer_files.path_of("gems")))
    if os.path.exists(gems):
        rows = hand_layers.gems(gems)
        keys = [g["piece"] for g in rows if g.get("piece")] + [p["piece"] for g in rows for p in g.get("parts") or () if p.get("piece")]
        add("gems_hand.json piece keys", keys, lambda k: resolve_key(k, pieces, nature))
        things = [g["model"] for g in rows if str(g.get("model", "")).startswith("building:")]
        add("gems_hand.json building: ids", things, lambda t: resolve_thing(t, root))
    waves = os.path.join(root, "tools", "place_by_hand", "house_waves.json")
    if os.path.exists(waves):
        paths_of("house_waves.json res:// paths", [r["model"] for r in load(waves).get("rows") or () if str(r.get("model") or "").startswith("res://")])
    rules = os.path.join(root, "data", "props", "rules.json")
    if os.path.exists(rules):
        names = []
        for kind in (load(rules).get("kinds") or {}).values():
            for piece in kind.get("pieces") or ():
                if isinstance(piece, dict):
                    names += [piece["piece"]] if piece.get("piece") else []
                    names += [a.get("piece") if isinstance(a, dict) else a for a in piece.get("any") or ()]
        add("rules.json piece names", names, lambda k: resolve_key(k, pieces, nature))
    kinds = os.path.join(root, "docs", "current", "room-kinds.md")
    if os.path.exists(kinds):
        prefixes = {k.split("_")[0] for k in set(pieces) | nature}
        with open(kinds, encoding="utf-8") as handle:
            tokens = [t for t in KEY.findall(handle.read()) if t.split("_")[0] in prefixes]
        add("room-kinds.md piece-like keys", tokens, lambda k: resolve_key(k, pieces, nature))
    return out


def tracked_text(root):
    """The repo's tracked text files (git), or all text files under the usual folders when git cannot list them."""
    try:
        listing = subprocess.run(["git", "-C", root, "ls-files"], capture_output=True, text=True, check=True).stdout.split("\n")
    except (OSError, subprocess.CalledProcessError):
        listing = [os.path.relpath(os.path.join(d, f), root) for top in ("data", "src", "bake", "tools", "docs", "tests")
                   for d, _n, fs in os.walk(os.path.join(root, top)) for f in fs]
    return [f for f in listing if f.endswith(TEXT_SUFFIX) and not f.startswith(NOT_USE)]


def named_nowhere(root, pieces):
    """The piece keys that no tracked text file names, by key or by the glb's file name."""
    wanted = {}
    for key, piece in pieces.items():
        wanted.setdefault(key, key)
        if isinstance(piece, dict) and piece.get("path"):
            wanted[stem_key(piece["path"])] = key
    seen = set()
    for rel in tracked_text(root):
        path = os.path.join(root, rel)
        try:
            if os.path.getsize(path) > BIG:
                continue
            with open(path, encoding="utf-8", errors="ignore") as handle:
                seen.update(t.lower() for t in TOKEN.findall(handle.read()))
        except OSError:
            continue
    return sorted(key for token, key in wanted.items() if token not in seen and key not in seen and key.lower() not in seen)


def loose_glbs(root, pieces):
    """The glbs under assets/props that are no installed piece; None when the assets are not pulled."""
    base = os.path.join(root, "assets", "props")
    if not os.path.isdir(base):
        return None
    paths = {p["path"] for p in pieces.values() if isinstance(p, dict) and p.get("path")}
    found = []
    for folder, _names, files in os.walk(base):
        for name in files:
            if name.lower().endswith(".glb"):
                res = "res://" + os.path.relpath(os.path.join(folder, name), root).replace(os.sep, "/")
                if res not in paths:
                    found.append(res)
    return sorted(found)


def request_rows(root):
    """[(thing id, status text)] of the table in docs/model-requests.md."""
    path = os.path.join(root, "docs", "model-requests.md")
    rows = []
    if not os.path.exists(path):
        return rows
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            if line.startswith("| `") and len(cells) >= 5 and re.fullmatch(r"`[a-z]+:[^`]+`", cells[0]):
                rows.append((cells[0].strip("`"), cells[4]))
    return rows


def request_findings(root):
    """(requested rows whose thing is installed, ids that appear more than once)."""
    rows = request_rows(root)
    installed = []
    for tid, status in rows:
        if status.lower().startswith("requested") and resolve_thing(tid, root):
            family, _, name = tid.partition(":")
            try:
                if load(os.path.join(root, "data", "things", family, name + ".json")).get("status") == "installed":
                    installed.append(tid)
            except (OSError, ValueError):
                pass
    twice = sorted(t for t, n in collections.Counter(t for t, _s in rows).items() if n > 1)
    return sorted(set(installed)), twice, len(rows)


def show(title, names, limit):
    print("  %s: %d" % (title, len(names)))
    for name in names[:limit]:
        print("      " + name)
    if len(names) > limit:
        print("      ... %d more" % (len(names) - limit))


def main(argv=None, root=ROOT):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--limit", type=int, default=20, help="how many unresolved names to print per source")
    args = ap.parse_args(argv)
    catalogue = load(os.path.join(root, "data", "props", "imported_pieces.json"))["pieces"]
    nature = nature_keys(root)
    print("asset_names (REPORT ONLY, exit 0): %d installed pieces, %d NatureKit pieces" % (len(catalogue), len(nature)))
    for source, info in hand_names(root, catalogue, nature).items():
        print("%s: %d names (%d distinct), %d unresolved%s" % (source, info["total"], info["distinct"], len(info["unresolved"]),
                                                               "; " + info["note"] if info.get("note") else ""))
        for name in info["unresolved"][:args.limit]:
            print("      " + name)
        if len(info["unresolved"]) > args.limit:
            print("      ... %d more" % (len(info["unresolved"]) - args.limit))
    print("review counts:")
    show("pieces named nowhere in the repo's text files (outside the piece lists)", named_nowhere(root, catalogue), args.limit)
    loose = loose_glbs(root, catalogue)
    if loose is None:
        print("  glbs under assets/props that are no piece: assets/props not pulled here, not counted")
    else:
        show("glbs under assets/props that are no piece", loose, args.limit)
    installed, twice, total = request_findings(root)
    show("model-requests.md rows marked requested whose thing is installed (of %d rows)" % total, installed, args.limit)
    show("model-requests.md ids that appear more than once", twice, args.limit)
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""The asset list (FEAT.398, ADR 0161): every installed piece (data/props/imported_pieces.json), what places it and the rooms that draw
it, read from the release bake's own outputs in pure Python (no Godot run). Generated after each release bake by tools/land.sh, never
edited by hand; it replaces the hand-kept "built, not used" page. Written to <storage>/asset-list/ (not committed).

    tools/asset_list.py build [--world=DIR] [--map=MAP] [--release=SHA] [--out=DIR]   write the list, print the change since the last one
    tools/asset_list.py unused [--kit=KIT] [--list=FILE]                             built, not used: the pieces no room draws, by kit
    tools/asset_list.py piece NAME... | room ID... [--list=FILE]                     one piece's rooms and placers; what one room draws
    tools/asset_list.py diff OLD NEW                                                 the change between two lists
    tools/asset_list.py placed [--list=FILE] [--out=FILE]                            the placed models the game loads at start

Exit 0 whatever the list says (ADR 0152: a report never fails a landing); 2 only when an input is missing.

Where each room's pieces come from (the bake's outputs; FEAT.398 step 1):
  props      every item overlay.var lays in a room (baked, listed, added, hand lines, accents) through data/props/rules.json (each
             kind's `pieces`, their `any` lists and the kind's `appearances`); an item with its own `pieces` (a hand line) counts
             those instead. A piece so used also names its stand-ins (stand_ins(): model_set's replaced and light pieces). A kind's lone piece is `drawn`; one of an `any` list, or a piece of
             an appearance the room's look does not name (a culture's, a facet's), is `may`: the game picks it by a hash of the room and
             slot, the room's culture and the item's state (PropLooks.any_piece()), which no output records.
  murals     data/props/murals.json `walls`: the pictures a room's wall art names, each the piece mural_NAME; `may`, since the
             game hangs one only where a wall can carry it.
  sides      side_pieces.bin (every composed side's pieces, by edge): a kit piece by its file (exact); a stone, log, fence... by its
             record's variant in its mesh's family (data/props/side_families.json, the bake's choice: exact).
  portals    edges.json.gz: each portal's model (the bake decides the entrance's look), counted in the room of its face; `models`, the
             house and room models stood over rooms; `doorway.file`, the kit doorways.
  sockets    surface.json `sockets`: each gem's piece and its parts on its rooms (laid and drawn only).
  mouths     mouth_seats.json `frames`: each cave mouth's frame model and leaf.
What no output says (so named, never counted): the scenery NatureKit grows from the land (trees, cover plants), stairs (ways.json),
murals by culture, the town kit and wall kits inside rooms (CaveKit), and every other model a system's code picks at run time. Those
pieces get the files that name them (tools/model_census.py's scan: code, pick lists, hand lines) and status `named`.
  pickers    a picker that chooses a piece by its catalogue row, never by its name, so no scan sees it (picked_by(), the one place):
             `way` rows (NatureKit.way_pieces() and RoomWaysBuilder.pick_model(): kind and material, never a hand_only row, stairs only
             with a slope; held to the game's own rule by tests/fixtures/way_pick.json, facts.json way.pick) and `entrance.looks` (the
             installed pieces model_pool.pieces_of() gives a look, the bake's and the game's building pool). Such a piece is `named` by
             "picker way KIND" or "picker entrance LOOK".

Status per piece: drawn (a room draws it for certain) | may (only as one of several) | named (a game or bake file names it, no output
counts it) | rule-only (only a rules kind no room holds names it) | unused (nothing names it, or only a catalogue listing in
CATALOGUE_ONLY, which places nothing). Built, not used = rule-only + unused.
"""
from __future__ import annotations

import argparse
import collections
import datetime
import gzip
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]
from bake.shared.gzip_io import gzip_writer  # noqa: E402
from bake.props import released as props_released  # noqa: E402
from bake.room_rules import model_pool  # noqa: E402
from bake.shared import side_key  # noqa: E402

SCHEMA = 1
PIECES = "data/props/imported_pieces.json"
RULES = "data/props/rules.json"
FAMILIES = "data/props/side_families.json"
MURALS = "data/props/murals.json"
UNUSED = ("rule-only", "unused")
CATALOGUE_ONLY = frozenset({"model_doors:models", "model_stand_ins:models", "tree_trial:_comment", "library:images"})
CATALOGUE_FILES = ("data/model_doors.json", "data/render/model_stand_ins.json", "data/images/library.json")
STATUSES = ("drawn", "may", "named", "rule-only", "unused")


# ----------------------------------------------------------------------------------------------------------------------------------
# reading
# ----------------------------------------------------------------------------------------------------------------------------------
def read(path, default=None):
    if not os.path.exists(path):
        return default
    opener = gzip.open if path.endswith(".gz") else open
    with opener(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def side_records(path):
    """(header, [(mesh index, edge index, variant)]) of side_pieces.bin, through its one reader (bake/side_pieces/side_pieces_file.py)."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from bake.side_pieces import side_pieces_file  # noqa: PLC0415
    head, rec = side_pieces_file.read(path)
    return head, list(zip(rec["mesh"].tolist(), rec["edge"].tolist(), rec["variant"].tolist()))


# ----------------------------------------------------------------------------------------------------------------------------------
# the uses: (room, piece or file, exact, label)
# ----------------------------------------------------------------------------------------------------------------------------------
class Uses:
    """use(room, name, exact, label): `name` a piece key or a res:// path (resolved to a piece by its path, else kept as a file)."""

    def __init__(self, pieces):
        self.pieces = pieces
        self.by_path = {str(row.get("path", "")): name for name, row in pieces.items() if row.get("path")}
        self.rooms = collections.defaultdict(dict)        # room -> {name: exact}
        self.labels = collections.defaultdict(lambda: collections.defaultdict(set))   # name -> label -> rooms
        self.files = collections.defaultdict(set)          # a model file that is no piece -> rooms

    def use(self, room, name, exact, label):
        if not name or not room:
            return
        name = self.by_path.get(name, name)
        room = str(room)
        if name not in self.pieces:
            if str(name).startswith("res://"):
                self.files[name].add(room)
            return
        self.rooms[room][name] = self.rooms[room].get(name, False) or bool(exact)
        self.labels[name][label].add(room)


def piece_values(node, pieces, out):
    """Every string value of a rules subtree that is a piece key (keys starting with '_' are comments, never read)."""
    if isinstance(node, dict):
        for k, v in node.items():
            if not str(k).startswith("_"):
                piece_values(v, pieces, out)
    elif isinstance(node, list):
        for v in node:
            piece_values(v, pieces, out)
    elif isinstance(node, str) and node in pieces:
        out.add(node)
    return out


def entry_names(entries, pieces):
    """(exact, may) of a `pieces` list: a lone `piece` is exact, and so is the `model` a built piece stands; an `any` list's models are may."""
    exact, may = set(), set()
    for entry in entries if isinstance(entries, list) else ():
        if not isinstance(entry, dict):
            continue
        if isinstance(entry.get("any"), list) and entry["any"]:
            may |= piece_values(entry["any"], pieces, set())
        elif entry.get("piece") in pieces:
            exact.add(entry["piece"])
        if entry.get("model") in pieces:
            exact.add(entry["model"])
    return exact, may


def kind_table(spec, pieces):
    """One rules kind: {"base": (exact, may), "looks": {look: (exact, may, swaps)}} where swaps says the look replaces the base pieces."""
    exact, may = entry_names(spec.get("pieces", []), pieces)
    rest = {k: v for k, v in spec.items() if k not in ("pieces", "appearances")}
    may |= piece_values(rest, pieces, set()) - exact
    looks = {}
    for look, swap in (spec.get("appearances") or {}).items():
        if not isinstance(swap, dict):
            continue
        e, m = entry_names(swap.get("pieces", []) + swap.get("add", []) if isinstance(swap.get("pieces", []), list) else [], pieces)
        if swap.get("piece") in pieces and not swap.get("any"):
            e.add(swap["piece"])
        m |= piece_values({k: v for k, v in swap.items() if k not in ("pieces", "add", "piece")}, pieces, set()) - e
        looks[look] = (e, m, "piece" in swap or isinstance(swap.get("pieces"), list))
    return {"base": (exact, may), "looks": looks}


def props_uses(uses, rooms, rules, key_to_id):
    """The room items (released.placings()) through the rules' kinds (see the header)."""
    kinds = rules.get("kinds", {})
    tables = {}
    # A look some room names (table:stone) is that item's own: it never stands in a room whose item names another or none. The
    # other appearances (a culture's, a facet's) may stand in any room of the kind.
    named_looks = collections.defaultdict(set)
    for items in rooms.values():
        for item in items:
            kind, _, look = str(item.get("prop", "")).split("@", 1)[0].partition(":")
            if look:
                named_looks[kind].add(look)
    for key, items in rooms.items():
        room = key_to_id.get(key, key)
        for item in items:
            name = str(item.get("prop", "")).split("@", 1)[0]
            kind, _, look = name.partition(":")
            chance = bool(item.get("accent"))
            if chance and name in uses.pieces:
                uses.use(room, name, False, "accents")
            if item.get("pieces"):
                for piece in item["pieces"]:
                    uses.use(room, str(piece), True, "props " + kind)
                continue
            spec = kinds.get(kind)
            if not isinstance(spec, dict):
                continue
            table = tables.get(kind) or tables.setdefault(kind, kind_table(spec, uses.pieces))
            exact, may = table["base"]
            label = "props " + kind
            mine = table["looks"].get(look)
            swapped = bool(mine and mine[2])
            for piece in exact:
                uses.use(room, piece, not swapped and not chance, label)
            for piece in may:
                uses.use(room, piece, False, label)
            for other, (e, m, _s) in table["looks"].items():
                if other != look and other in named_looks[kind]:
                    continue
                for piece in e | m:
                    uses.use(room, piece, other == look and piece in e and not chance, "%s:%s" % (label, other))


def stand_ins(models, name):
    """The other pieces the game may load where piece `name` is used (rules.json model_set): the one `replaced` puts in its place
    (ModelSet.entry_in()), and in the light build its `light_pairs` piece, else its `light_of` one (NatureMeshes.drawn_piece())."""
    full = models.get("replaced", {}).get(name, name)
    placed = models.get("light_of", {}).get(full, full)
    pairs = models.get("light_pairs", {})
    return {full, pairs.get(full, pairs.get(placed, placed))} - {name}


def mural_uses(uses, murals, key_to_id):
    for key, row in (murals.get("walls") or {}).items():
        for art in row.get("pieces") or []:
            if art.get("medium") == "framed_painting" or not art.get("picture"):
                continue
            for picture in [art["picture"]] + list(art.get("also") or []):
                named = str(picture).removeprefix("mural_")
                under = named.replace("-", "_")
                piece = next((n for n in ("mural_" + named, named, under + "_relief", under) if n in uses.pieces), None)
                uses.use(key_to_id.get(key, key), piece, False, "murals wall art")


def side_uses(uses, head, records, models):
    meshes, kits, edges = head.get("meshes", []), (head.get("kits") or {}).get("meshes", {}), head.get("edges", [])
    seen = set()
    for mesh, edge, variant in records:
        if (mesh, edge, variant) in seen or mesh >= len(meshes) or edge >= len(edges):
            continue
        seen.add((mesh, edge, variant))
        name = meshes[mesh]
        if name.startswith("kit:"):
            path = str((kits.get(name) or {}).get("path", ""))
            targets, exact, label = [path], True, "sides kit"
        else:
            family = (models.get(name) or {}).get("models") or []
            targets, exact, label = family[variant:variant + 1], True, "sides " + name
        for room in side_key.rooms_of(edges[edge]):
            for target in targets:
                uses.use(room, target, exact, label)


def edge_uses(uses, edges):
    for room, path in (edges.get("models") or {}).items():
        uses.use(room, path, True, "room model")
    for edge in edges.get("edges", []):
        portal = edge.get("portal") or {}
        face = edge.get(portal.get("face") or "a")
        for field in ("model", "entrance_model", "in_piece"):
            uses.use(face, portal.get(field), True, "portal " + field)
        for doorway in (edge.get(name) or {} for name in ("doorway", "doorway_a", "doorway_b")):
            if doorway.get("file"):
                for room in (edge.get("a"), edge.get("b")):
                    uses.use(room, "res://assets/%s.glb" % doorway["file"], True, "doorway")


def socket_uses(uses, surface):
    sockets = (surface or {}).get("sockets") or {}
    for gem in list(sockets.get("list") or []) + list(sockets.get("floor") or []):
        if not gem.get("laid") or gem.get("drawn") is False:
            continue
        names = [gem.get("piece")] + [p.get("piece") for p in gem.get("parts") or [] if isinstance(p, dict)]
        for room in gem.get("rooms") or {}:
            for name in names:
                uses.use(room, name, True, "socket " + str(gem.get("id", "")))


def mouth_uses(uses, seats):
    for key, frame in ((seats or {}).get("frames") or {}).items():
        room = str(key).split(":", 1)[0]
        for field in ("model", "leaf"):
            uses.use(room, frame.get(field), True, "cave mouth " + field)


def picked_by(name, row, pieces, root=ROOT):
    """{label: {"kind": "picker", "n": 1}} of every attribute picker that may return piece `name` of catalogue `pieces` (see the header)."""
    labels = {}
    way = row.get("way") or {}
    if way.get("kind") and way.get("materials") and not way.get("hand_only") and (way["kind"] != "stairs" or float(way.get("slope") or 0) > 0):
        labels["picker way " + str(way["kind"])] = {"kind": "picker", "n": 1}
    for look in (row.get("entrance") or {}).get("looks") or ():
        if name in model_pool.pieces_of(look, pieces, root):
            labels["picker entrance " + str(look)] = {"kind": "picker", "n": 1}
    return labels


# ----------------------------------------------------------------------------------------------------------------------------------
# the list
# ----------------------------------------------------------------------------------------------------------------------------------
def status_of(exact_rooms, may_rooms, named):
    if exact_rooms:
        return "drawn"
    if may_rooms:
        return "may"
    kinds = {v["kind"] for label, v in named.items() if label not in CATALOGUE_ONLY}
    if kinds - {"rule"}:
        return "named"
    return "rule-only" if kinds else "unused"


def assemble(uses, named, release="", made="", root=ROOT):
    pieces_out = {}
    named = {name: dict(labels) for name, labels in named.items()}
    models = read(os.path.join(root, RULES), {}).get("model_set", {})
    for name, row in uses.pieces.items():
        mine = {**named.get(name, {}), **picked_by(name, row, uses.pieces, root)}
        if uses.labels.get(name) or status_of(0, 0, mine) == "named":
            for other in stand_ins(models, name):
                if other in uses.pieces:
                    named.setdefault(other, {})["stands for " + name] = {"kind": "stand-in", "n": 1}
    for name, row in sorted(uses.pieces.items()):
        rooms = [r for r, got in uses.rooms.items() if name in got]
        exact = [r for r in rooms if uses.rooms[r][name]]
        mine = {**named.get(name, {}), **picked_by(name, row, uses.pieces, root)}
        pieces_out[name] = {
            "kit": row.get("kit", ""), "what": row.get("what", ""), "path": row.get("path", ""),
            "status": status_of(exact, rooms, mine), "rooms": len(exact), "may_rooms": len(rooms) - len(exact),
            "by": {label: len(r) for label, r in sorted(uses.labels.get(name, {}).items())},
            "named_by": sorted(mine)[:12] + (["+%d more" % (len(mine) - 12)] if len(mine) > 12 else []),
        }
    counts = collections.Counter(p["status"] for p in pieces_out.values())
    return {"schema": SCHEMA, "release": release, "made": made, "what": __doc__.split("\n\n")[0],
            "counts": {s: counts.get(s, 0) for s in STATUSES}, "pieces": pieces_out,
            "files": {path: len(r) for path, r in sorted(uses.files.items())},
            "rooms": {room: {name: "drawn" if exact else "may" for name, exact in sorted(got.items())} for room, got in sorted(uses.rooms.items())}}


def generate(world, map_path=None, root=ROOT, release="", scan=True):
    """The list from a bake's outputs (`world`: a data/world folder) and the tree at `root`."""
    pieces = read(os.path.join(root, PIECES))["pieces"]
    uses = Uses(pieces)
    key_to_id = {}
    if map_path and os.path.exists(map_path):
        from bake.inputs import pandora_survey
        from bake.shared import keys as room_keys
        mm = pandora_survey.load_mmapper(map_path)
        key_to_id = {key: str(i) for i, key in room_keys.overlay_keys(mm).items()}
    props_uses(uses, props_released.placings(world), read(os.path.join(root, RULES), {}), key_to_id)
    mural_uses(uses, read(os.path.join(root, MURALS), {}), key_to_id)
    sides = os.path.join(world, "side_pieces.bin")
    if os.path.exists(sides):
        side_uses(uses, *side_records(sides), read(os.path.join(root, FAMILIES))["families"])
    edge_uses(uses, read(os.path.join(world, "edges.json.gz"), {}))
    socket_uses(uses, read(os.path.join(world, "surface.json"), {}))
    mouth_uses(uses, read(os.path.join(world, "mouth_seats.json"), {}))
    named = {}
    if scan:
        import model_census as mc
        named = mc.scan_current(mc.lookup_of(pieces), mc.tracked_sources())
    return assemble(uses, named, release, datetime.date.today().isoformat(), root)


def changes(old, new):
    """The change between two lists: {"installed_unused", "stopped", "started", "removed"} (piece names, sorted)."""
    was, now = old.get("pieces", {}), new.get("pieces", {})
    drawn = lambda p: p.get("status") in ("drawn", "may")
    return {"installed_unused": sorted(n for n, p in now.items() if n not in was and not drawn(p)),
            "installed_drawn": sorted(n for n, p in now.items() if n not in was and drawn(p)),
            "stopped": sorted(n for n, p in now.items() if n in was and drawn(was[n]) and not drawn(p)),
            "started": sorted(n for n, p in now.items() if n in was and not drawn(was[n]) and drawn(p)),
            "removed": sorted(n for n in was if n not in now)}


def summary(old, new, limit=12):
    c = new["counts"]
    lines = ["asset list %s: %d pieces: drawn %d, may %d, named %d, built not used %d (rule-only %d, unused %d)" % (
        new.get("release") or "?", len(new["pieces"]), c["drawn"], c["may"], c["named"], c["rule-only"] + c["unused"], c["rule-only"], c["unused"])]
    if old is None:
        return lines + ["  no earlier list to compare with"]
    lines[0] += " (since %s)" % (old.get("release") or "?")
    said = {"installed_unused": "newly installed, never drawn", "installed_drawn": "newly installed and drawn", "stopped": "stopped being drawn",
            "started": "drawn now, were not", "removed": "no longer installed"}
    for key, names in changes(old, new).items():
        if names:
            lines.append("  %s (%d): %s%s" % (said[key], len(names), ", ".join(names[:limit]), ", ..." if len(names) > limit else ""))
    return lines + (["  no change in what is drawn"] if len(lines) == 1 else [])


# ----------------------------------------------------------------------------------------------------------------------------------
# the command
# ----------------------------------------------------------------------------------------------------------------------------------
def out_dir():
    from bake.shared import paths
    return os.path.join(paths.storage(), "asset-list")


def save(data, folder):
    os.makedirs(folder, exist_ok=True)
    name = "asset-list-%s.json.gz" % (data.get("release") or data.get("made") or "now")
    path = os.path.join(folder, name)
    with gzip_writer(path, "wt") as handle:
        json.dump(data, handle, indent=0, sort_keys=True)
    shutil.copyfile(path, os.path.join(folder, "latest.json.gz"))
    return path


def cmd_build(a):
    world = a.world or os.path.join(ROOT, "data", "world")
    if not os.path.isdir(world):
        print("asset_list: no bake outputs in %s" % world, file=sys.stderr)
        return 2
    map_path = a.map
    if not map_path:
        from bake.shared import paths
        map_path = paths.map_path()
    folder = a.out or out_dir()
    old = read(os.path.join(folder, "latest.json.gz"))
    new = generate(world, map_path, release=a.release or "")
    path = save(new, folder)
    print("\n".join(summary(old, new)))
    print("  written: %s" % path)
    return 0


def cmd_unused(a):
    data = read(a.list or os.path.join(out_dir(), "latest.json.gz"))
    if data is None:
        print("asset_list: no list yet (tools/asset_list.py build)", file=sys.stderr)
        return 2
    by = collections.defaultdict(list)
    for name, p in data["pieces"].items():
        if p["status"] in UNUSED and (not a.kit or p["kit"] == a.kit):
            by[p["kit"] or "(no kit)"].append((p["status"], name))
    print("built, not used, release %s (%s): %d pieces" % (data.get("release") or "?", data.get("made", ""), sum(map(len, by.values()))))
    for kit, rows in sorted(by.items(), key=lambda kv: (-len(kv[1]), kv[0])):
        print("\n%s (%d)" % (kit, len(rows)))
        for status, name in sorted(rows):
            print("  %-10s %s" % (status, name))
    return 0


def cmd_show(a):
    data = read(a.list or os.path.join(out_dir(), "latest.json.gz"))
    if data is None:
        print("asset_list: no list yet (tools/asset_list.py build)", file=sys.stderr)
        return 2
    table = data["pieces"] if a.what == "piece" else data["rooms"]
    for name in a.names:
        print("%s %s: %s" % (a.what, name, json.dumps(table.get(name, "not in the list"), indent=1, sort_keys=True)))
    return 0


PLACED = os.path.join("data", "render", "placed_models.json")


def placed(data, root=ROOT):
    kits = sorted(data.get("files", {}).items(), key=lambda kv: (-kv[1], kv[0]))
    pieces = sorted(((p["path"], p.get("rooms", 0) + p.get("may_rooms", 0)) for p in data.get("pieces", {}).values()
                     if p.get("status") in ("drawn", "may") and p.get("path")), key=lambda kv: (-kv[1], kv[0]))
    models = []
    for path, _ in kits + pieces:
        if path not in models and os.path.isfile(os.path.join(root, path.removeprefix("res://"))):
            models.append(path)
    return models


def cmd_placed(a):
    data = read(a.list or os.path.join(out_dir(), "latest.json.gz"))
    if data is None:
        print("asset_list: no list yet (tools/asset_list.py build)", file=sys.stderr)
        return 2
    models = placed(data)
    out = a.out or os.path.join(ROOT, PLACED)
    with open(out, "w", encoding="utf-8") as handle:
        json.dump({"what": "Every model a room of the release places, kits first, then by rooms (tools/asset_list.py placed; ADR 0404)",
                   "release": data.get("release") or "", "made": data.get("made") or "", "models": models}, handle, indent=1)
        handle.write("\n")
    print("asset_list: %d placed models of release %s written to %s" % (len(models), data.get("release") or "?", out))
    return 0


def cmd_diff(a):
    print("\n".join(summary(read(a.old), read(a.new))))
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build")
    b.add_argument("--world", default="")
    b.add_argument("--map", default="")
    b.add_argument("--release", default="")
    b.add_argument("--out", default="")
    u = sub.add_parser("unused")
    u.add_argument("--kit", default="")
    u.add_argument("--list", default="")
    for what in ("piece", "room"):
        s = sub.add_parser(what)
        s.add_argument("names", nargs="+")
        s.add_argument("--list", default="")
        s.set_defaults(what=what)
    d = sub.add_parser("diff")
    d.add_argument("old")
    d.add_argument("new")
    pl = sub.add_parser("placed")
    pl.add_argument("--list", default="")
    pl.add_argument("--out", default="")
    a = ap.parse_args(argv)
    return {"build": cmd_build, "unused": cmd_unused, "piece": cmd_show, "room": cmd_show, "diff": cmd_diff, "placed": cmd_placed}[a.cmd](a)


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
# ticket: FEAT.354
"""The materials census (block B9, 2026-11-30; FIX.444, FEAT.313, FEAT.174, FEAT.354, MAPEDIT.1269 1271 1256 1217 1249): for every room, the
material its words state for rock, ground and water against the material the bake and the game draw there. Read-only; it changes nothing,
and the proof rooms are not special cased.

What a room STATES (never decided here a second time; the project's readers):
  ice          bake/words.py ICE_FACE (the land face's own words) and, wider, ICE_ROOM here: ice, icy, frozen, glacier, icicles, frost;
  frozen_pool  FROZEN_WATER here: a frozen pool, pond, lake, stream, or water iced over (the surface of the water, not the rock);
  hewn_stone   HAND_CUT_WORDS reduced to its stone-finish words (hewn, carved, chiselled; not mines: a place) and
               the readings' walls `hewn_rock` (data/overlays/readings_materials.json, tools/readings_materials.py);
  pale_rock    bake/cave_shell/tone.py WORDS "pale" (limestone, chalk, marble, quartz in a sentence naming the rock);
  floor:<kind> the readings' floor kind (readings_materials.json `floor`: flagstones, cobbles, tiles, marble, planks, rushes, broken; earth
               and sand where the room is a street).

What the bake and the game DRAW, by who owns the room (bake/cave_shell/rooms.py frame_rooms(), the one owner rule):
  shell    the cave shell's rock: its finish (natural, rough, finished) and a tint (tone.TONES soot, damp, rust, pale); NO material: no ice,
           no hewn texture, no floor but rock;
  kit      a people's wall kit (the built room): its masonry, no ice;
  land     the open land: the face family of a side (bake/face_kinds.py edge_kind(): ICE_FACE words give the `ice` family) and the terrain's
           paint; the stated floor of every terrain (bake/room_floors.py decide(): the bake writes room_floors.json, the game lays it; the shell's and water's left out;
           that file) only on terrain INDOORS and on a CITY street.

Classes (a room once a class per material; each row names the room, its frame, owner, terrain and what it said):

  stated_not_drawn      the words state a material and nothing draws it: `drawn` says what draws the room instead (shell rock, kit, plain land
                        face, terrain paint, water as water). Counts by material and by what draws it.
  met                   the words state it and a drawer takes it: ice face on land (GOOD), pale rock with the shell's "pale" tint, hewn stone in
                        a hand-cut shell or a kit, a stated floor the game lays. The GOOD rooms of B9 land here and are never stated_not_drawn.
  tone_without_words    a shell room whose tint is the pilot's hand list (data/cave_shell_pilot.json `tone`) and whose words say none: list only.

Materials the game has NO class or texture for at all (listed by the report: model/texture requests, not bake rules): ice rock in the cave
shell and in a wall kit, an ice or frozen ground floor (FLOOR_KINDS has none), a frozen water surface, hewn stone as a shell material.

    python3 tools/materials_census.py [--world=DIR] [--map=FILE] [--room=ID ...] [--material=NAME ...] [--json]
"""
from __future__ import annotations

import argparse
import collections
import json
import os
import re
import sys
import time

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(TOOLS))
sys.path.insert(0, TOOLS)
from bake.paths import ROOT  # noqa: E402
from bake import words as W  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.cave_shell import tone as T  # noqa: E402
from bake import room_floors as RF  # noqa: E402

ICE_ROOM = re.compile(r"\b(?:ice|icy|icicles?|frozen|glaciers?|permafrost|frost\w*|rime)\b", re.I)
FROZEN_WATER = re.compile(r"\b(?:frozen (?:pools?|ponds?|lakes?|streams?|rivers?|water|brooks?|puddles?|surface)"
                          r"|ice[- ]covered (?:pools?|ponds?|lakes?|streams?|water)|(?:pools?|ponds?|lakes?|streams?|water) (?:is |are )?(?:frozen|iced over)"
                          r"|(?:sheet|layer|skin|crust) of ice)\b", re.I)
STONE_FINISH = ("hewn", "carved", "chisel", "chiselled", "chiselled")
HAND_CUT_WORDS = re.compile(r"\b(hewn|carved|chisell?ed|chisel|mines?|mining|delved|excavat\w*|quarr(?:y|ies))\b", re.I)   # (the cave shell's, until FIX.816)
CLASSES = ("stated_not_drawn", "met", "tone_without_words")
MATERIALS = ("ice", "frozen_pool", "hewn_stone", "pale_rock", "floor")
NO_CLASS = {   # materials the game has no class or texture for at all: a model/texture request (docs/model-requests.md), not a bake rule
    "ice": ["ice rock for the cave shell (the shell's rock takes soot, damp, rust and pale tints only: tone.TONES)",
            "ice in a wall kit (no ice kit among the people's kits)",
            "ice or frozen ground as a floor (material_rule.gd FLOOR_KINDS has none)"],
    "frozen_pool": ["a frozen water surface (no water stage reads frozen or ice: a frozen pool is a plain water plate)"],
    "hewn_stone": ["hewn / worked stone as a shell rock material (the shell has finishes natural, rough, finished, and no hewn texture)"],
}


game_tables = RF.game_tables   # the game's one table of floors it has a texture for (bake/room_floors.py reads it from the file)


# --- the rules (pure: tests/test_materials_census.py) ---------------------------------------------------------------------------------

def stated(name: str, desc: str, said: dict | None = None, terrain: str = "") -> dict:
    """{material: what it was said by} of one room: its name and words, and `said` the readings' materials row ({"floor", "walls"})."""
    text = "%s . %s" % (name or "", desc or "")
    said = said or {}
    out = {}
    if ICE_ROOM.search(text):
        out["ice"] = "ice_face" if W.ICE_FACE.search(text) else "ice_word"
    if FROZEN_WATER.search(text):
        out["frozen_pool"] = FROZEN_WATER.search(text).group(0).lower()
    cut = [m.lower() for m in HAND_CUT_WORDS.findall(text) if m.lower() in STONE_FINISH]
    if cut:
        out["hewn_stone"] = cut[0]
    elif said.get("walls") == "hewn_rock":
        out["hewn_stone"] = "readings walls hewn_rock"
    if T.of_text(desc or "") == "pale":
        out["pale_rock"] = "tone pale"
    floor = RF.stated_floor(said, terrain)
    if floor:
        out["floor:" + floor] = "readings floor"
    return out


def what_draws(owner: str, terrain: str) -> str:
    """What draws a room's ground and rock: "shell" (the cave shell's rock), "kit" (a people's wall kit) or "land" (the land's faces and paint)."""
    if owner in R.FINISHES:
        return "shell"
    return "kit" if owner == "built" else "land"


def classify(said: dict, owner: str, kit: str, terrain: str, tone: str, tables: dict, hand_tone: bool = False, hand_streets: bool = False) -> list:
    """[(class, material, drawn)] of one room: `said` stated(), `owner` frame_rooms()'s ("natural", "rough", "finished", "built") or "land",
    its kit, MMapper terrain, the shell's tone and whether the pilot's hand list gave it."""
    drawer = what_draws(owner, terrain)
    out = []
    for material, by in said.items():
        base = material.split(":")[0]
        if base == "ice":
            if drawer == "land" and by == "ice_face":
                out.append(("met", "ice", "land face ice"))
            else:
                out.append(("stated_not_drawn", "ice", {"shell": "shell rock (tint only)", "kit": "wall kit", "land": "plain land"}[drawer]))
        elif base == "frozen_pool":
            out.append(("stated_not_drawn", "frozen_pool", "water plate"))
        elif base == "hewn_stone":
            if terrain not in R.CAVE_TERRAINS:
                continue            # a carved step or a carved door in the open: not a rock material
            if owner == "natural":
                out.append(("stated_not_drawn", "hewn_stone", "shell rock natural"))
            else:
                out.append(("met", "hewn_stone", "shell rock " + owner if drawer == "shell" else "kit" if drawer == "kit" else "land"))
        elif base == "pale_rock":
            if drawer == "shell" and tone == "pale":
                out.append(("met", "pale_rock", "shell tone pale"))
            elif drawer == "shell":
                out.append(("stated_not_drawn", "pale_rock", "shell tone " + (tone or "none")))
        elif base == "floor":
            kind = material.split(":")[1]
            laid, why = RF.decide(kind, terrain, owner, tables, hand_streets, R.FINISHES)
            if laid:
                out.append(("met", material, "bake floor " + terrain))
            else:
                out.append(("stated_not_drawn", material, {"shell": "shell rock floor", "water": "water", "hand": "hand street",
                                                           "no_texture": "no texture"}.get(why, "terrain paint " + terrain)))
    if hand_tone and tone and tone != T.of_text(""):
        out.append(("tone_without_words", "tone:" + tone, "pilot hand list"))
    return out


# --- reading the bake's world and the map -----------------------------------------------------------------------------------------------

def census(world: str, map_path: str | None = None, say=None) -> dict:
    """{"rooms", "counts", "ids", "rows", "no_class"} over every room of the map: stated against drawn."""
    edges = os.path.join(world, "edges.json.gz")
    map_path = map_path or R.default_map()
    table, names = R.sources(edges, map_path)
    with open(os.path.join(ROOT, "data", "cave_shell_pilot.json"), encoding="utf-8") as handle:
        pilot = json.load(handle)
    tables = game_tables()
    materials, key_of = RF.readings_materials(map_path)
    hand = RF.hand_street_rooms(key_of)
    owned = {}
    for frame, body in table["frames"].items():
        rooms = R.frame_rooms(table, body["rooms"], names, pilot)
        for k, room in rooms.items():
            owned.setdefault(k, (frame, room))
        if say:
            say(frame)
    rows = []
    for k, said_room in names.items():
        name, desc, terrain = said_room.get("name", ""), said_room.get("desc", ""), said_room.get("terrain", "")
        said = stated(name, desc, materials.get(k), terrain)
        frame, room = owned.get(k, ("", None))
        owner = room.owner if room else "land"
        hand_tone = k in (pilot.get("tone") or {})
        tone = (pilot.get("tone") or {}).get(k, T.of_text(desc)) if owner in R.FINISHES else ""
        for cls, material, drawn in classify(said, owner, room.kit if room else "", terrain, tone, tables, hand_tone and owner in R.FINISHES, k in hand):
            if cls == "tone_without_words" and T.of_text(desc):
                continue
            rows.append({"class": cls, "material": material, "drawn": drawn, "room": k, "name": name, "frame": frame, "owner": owner,
                         "terrain": terrain, "said": said.get(material, "")})
    counts = collections.defaultdict(collections.Counter)
    ids = collections.defaultdict(list)
    for r in rows:
        counts[r["class"] + ":" + r["material"]][r["drawn"]] += 1
        ids[r["class"] + ":" + r["material"]].append(r["room"])
    return {"rooms": len(names), "counts": {k: dict(v) for k, v in sorted(counts.items())},
            "ids": {k: sorted(v, key=lambda s: int(s) if s.isdigit() else 0) for k, v in sorted(ids.items())}, "rows": rows, "no_class": NO_CLASS}


def totals(out: dict) -> dict:
    """The four report-only totals of the bands: rooms by material whose stated material is not drawn."""
    n = collections.Counter()
    for key, drawn in out["counts"].items():
        cls, material = key.split(":", 1)
        if cls == "stated_not_drawn":
            n[material.split(":")[0]] += sum(drawn.values())
    return {m: n[m] for m in ("ice", "frozen_pool", "hewn_stone", "floor")}


def bands(out: dict) -> list:
    """The report-only band lines of data/count_bands.json (B9), one a material: never a failure."""
    from bake import count_bands
    n = totals(out)
    say = "materials census: %d rooms whose words state %s that nothing draws"
    return [count_bands.check("materials_ice_not_drawn", n["ice"], say % (n["ice"], "ice"))[1],
            count_bands.check("materials_frozen_pool_not_drawn", n["frozen_pool"], say % (n["frozen_pool"], "a frozen pool"))[1],
            count_bands.check("materials_hewn_not_drawn", n["hewn_stone"], say % (n["hewn_stone"], "hewn stone"))[1],
            count_bands.check("materials_floor_not_drawn", n["floor"], say % (n["floor"], "a floor"))[1]]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"), help="a baked world folder (edges.json.gz is read from it)")
    ap.add_argument("--map", help="the map (default: the store's current map)")
    ap.add_argument("--room", action="append", help="list only this room's rows (repeatable)")
    ap.add_argument("--material", action="append", help="list only rows of this material (ice, frozen_pool, hewn_stone, pale_rock, floor:...)")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)
    started = time.time()
    out = census(args.world, args.map)
    shown = [r for r in out["rows"] if (not args.room or r["room"] in args.room) and (not args.material or r["material"].split(":")[0] in args.material
                                                                                     or r["material"] in args.material)]
    if args.json:
        print(json.dumps(dict(out, rows=shown, seconds=round(time.time() - started, 1)), indent=1))
        return 0
    print("materials census: %d rooms, %.1f s" % (out["rooms"], time.time() - started))
    for key, drawn in out["counts"].items():
        print("  %-34s %5d  %s" % (key, sum(drawn.values()), ", ".join("%s %d" % kv for kv in sorted(drawn.items(), key=lambda kv: -kv[1]))))
    print("\n".join("  " + line for line in bands(out)))
    print("no class or texture in the game:")
    for m, lines in out["no_class"].items():
        for line in lines:
            print("  %-12s %s" % (m, line))
    print("%-18s %-16s %-9s %-26s %-6s %s" % ("class", "material", "room", "name", "owner", "drawn"))
    for r in shown[:60] if not (args.room or args.material) else shown:
        print("%-18s %-16s %-9s %-26s %-6s %s" % (r["class"], r["material"], r["room"], r["name"][:26], r["owner"][:6], r["drawn"]))
    if len(shown) > 60 and not (args.room or args.material):
        print("... %d rows more (--json, --material, --room)" % (len(shown) - 60))
    return 0


if __name__ == "__main__":
    sys.exit(main())

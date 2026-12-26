"""A gate is drawn as a gate in a wall, never with towers (FIX.522; the user, 2026-11-14, at Before the Gates 15759: "Get rid of that
2 white towers model. It just never fits, never, nowhere. THIS IS NOT A TOWER. ITS JUST A GATE"). A contract that forbids the old way
across the tree and the shipped data, its count held at 0 (tests/gate_not_towers_smoke.gd holds the game's side):

- the bake's gate pick (bake/planes/building_fronts.py GATE_LOOK, a city's gate and a place's front gate) names no tower;
- no hand line (data/overlays/*.json, tools/place_by_hand/*.json) gives a place drawn as a gate (`icon: gate`) a tower's model;
- the castle set's keep and wall between towers have no entrance look (data/props/imported_pieces.json and its kit file), and no code
  names them or an entrance look "castle"; PortalIcon keeps no towers for its gate (GATE_TOWER_HEIGHT)."""
import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

TOWER_PIECES = ("entrance_castle_keep", "entrance_castle_wall_towers")
TOWER_LOOKS = ("tower", "ruined_tower", "white_tower", "dark_keep")
# The old way in code: the castle's tower models named, the castle look, the towers of PortalIcon's gate.
FORBIDDEN = re.compile(r"\bentrance_castle_(?:keep|wall_towers)\b|\"castle\"\s*:\s*\[|\bGATE_TOWER_HEIGHT\b")
CODE_DIRS = ("src", "bake", "tools")
CODE_EXT = (".gd", ".py", ".sh")


def pieces():
    with open(os.path.join(ROOT, "data", "props", "imported_pieces.json"), encoding="utf-8") as handle:
        doc = json.load(handle)
    return doc.get("pieces", doc)


def tower_paths(table):
    """The res:// paths (and basenames) of every installed piece that is a tower: the castle set's, and every piece of a tower's look."""
    out = set()
    for name, row in table.items():
        if not isinstance(row, dict):
            continue
        looks = (row.get("entrance") or {}).get("looks") or []
        if name in TOWER_PIECES or any(look in TOWER_LOOKS for look in looks):
            out.add(name)
            out.add(str(row.get("path", "")))
            out.add(os.path.basename(str(row.get("path", ""))))
    out.discard("")
    return out


def gates_with_models(node, where, found):
    """Every dict under `node` drawn as a gate (`icon: gate`) that names a `model`: (where, model)."""
    if isinstance(node, dict):
        if node.get("icon") == "gate" and node.get("model"):
            found.append((where, str(node["model"])))
        for key, value in node.items():
            gates_with_models(value, "%s/%s" % (where, key), found)
    elif isinstance(node, list):
        for i, value in enumerate(node):
            gates_with_models(value, "%s[%d]" % (where, i), found)


class GateNotTowers(unittest.TestCase):
    def test_no_gate_is_drawn_with_towers(self):
        from bake.planes import building_fronts as bf
        table = pieces()
        towers = tower_paths(table)
        offences = []
        from bake.room_rules import model_pool
        for culture, look in bf.GATE_LOOK.items():
            for piece in model_pool.pieces_of(look):
                if piece in towers or "tower" in piece.lower():
                    offences.append("GATE_LOOK[%r] = %s draws %s" % (culture, look, piece))
        for piece in TOWER_PIECES:
            if (table.get(piece) or {}).get("entrance"):
                offences.append("%s has an entrance look" % piece)
        with open(os.path.join(ROOT, "data", "props", "meshy_kits", "entrances.json"), encoding="utf-8") as handle:
            for item in (json.load(handle).get("items") or {}).values():
                if "entrance_" + str(item.get("piece", "")) in TOWER_PIECES and item.get("entrance"):
                    offences.append("entrances.json %s has an entrance look" % item.get("name"))
        hand = [os.path.join(ROOT, "data", "overlays", f) for f in sorted(os.listdir(os.path.join(ROOT, "data", "overlays"))) if f.endswith(".json")]
        hand += [os.path.join(ROOT, "tools", "place_by_hand", f) for f in sorted(os.listdir(os.path.join(ROOT, "tools", "place_by_hand"))) if f.endswith(".json")]
        for path in hand:
            with open(path, encoding="utf-8") as handle:
                doc = json.load(handle)
            found = []
            gates_with_models(doc, os.path.relpath(path, ROOT), found)
            for where, model in found:
                if model in towers or os.path.basename(model) in towers or "tower" in os.path.basename(model).lower():
                    offences.append("%s: a gate drawn as %s" % (where, model))
        for top in CODE_DIRS:
            for folder, _dirs, files in os.walk(os.path.join(ROOT, top)):
                for name in files:
                    if not name.endswith(CODE_EXT):
                        continue
                    path = os.path.join(folder, name)
                    with open(path, encoding="utf-8", errors="replace") as handle:
                        for n, line in enumerate(handle, 1):
                            if FORBIDDEN.search(line):
                                offences.append("%s:%d: %s" % (os.path.relpath(path, ROOT), n, line.strip()[:120]))
        self.assertEqual(offences, [], "a gate drawn with towers (0 allowed): %d" % len(offences))

    def test_course_gate_is_a_hut_behind_its_course(self):
        """FIX.569 (the user, 2026-11-20, at Birch Gate 10332: "not as city triumph arc. This place is some village"; 2026-11-27: "Now there is
        nothing drawn, no gate at all, no model for the village"): a way whose piece is a gate of the land's course (DoorLook.PIECE_COURSE)
        never takes the city's gate model; its place stands as a hut set back past the side (COURSE_GAP), never inside the room, and its side
        keeps its course either side (beyond() None), which the miniature behind does not hold; the fort's gate piece is still a gate front."""
        from bake.side_pieces import side_miniature as sm
        from bake.planes import building_fronts as bf, front_rules

        def edge(piece):
            return {"key": "1:east|2:west", "a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "way_kind": "portal",
                    "door": {"leaf": "field_gate"}, "portal": {"face": "a", "look": "model", "by": "front", "piece": piece}}
        self.assertNotIn(front_rules.COURSE, front_rules.PIECES)
        fronts = front_rules.fronts_of([edge(front_rules.COURSE)])
        self.assertEqual([(f["piece"], f.get("course")) for f in fronts], [("hut", True)])
        self.assertNotEqual(bf.look_of(fronts[0]["piece"], "", ""), bf.GATE_LOOK.get("", ""))
        self.assertGreater(bf.COURSE_GAP, 0.0)
        self.assertIsNone(front_rules.beyond(edge(front_rules.COURSE), "1"))
        self.assertTrue(sm.course_gate(edge(front_rules.COURSE)))
        self.assertFalse(sm.course_gate(edge("gate")))
        self.assertEqual([f["piece"] for f in front_rules.fronts_of([edge("gate")])], ["gate"])

    def test_course_gate_row_hangs_its_gate(self):
        """FIX.569 (round 2): a course gate's entrance row is the side's own (its type, the gate hung in it), never "model": the place's hut
        stands behind the course and holds no door; a way-in model's row stays "model"."""
        from bake.side_pieces import side_bodies as sb
        rec = {"entrance": {"type": "gap", "width": 2.4, "along": 0.0, "faces": {}, "frame": "posts", "leaf": "field_gate"}}
        sides = {"1:east|2:west": rec, "3:east|4:west": rec}
        rows = sb.entrances_of(sides, list(sides), models={"1:east", "3:east"}, courses={"1:east|2:west"})
        self.assertEqual(rows["1:east|2:west"][2], "gap")
        self.assertEqual(rows["3:east|4:west"][2], "model")

    def test_a_secret_is_laid_as_its_door_where_a_room_names_it(self):
        """ADR 0504, FIX.1508: a side is laid whole as a secret only where both faces are covered (Doors.covers(), the edge's `covered_a` and
        `covered_b`); with one face covered it is laid as the open face holds the door, and the row names the covered one."""
        from bake.side_pieces import side_portals as sp
        looks = {"1:east": {"secret": True, "leaf": "kit", "flags": ["HIDDEN"], "cover": "rocks"}, "2:west": {"secret": True, "leaf": "slab", "flags": ["HIDDEN"], "cover": "rocks"}}

        def laid(a, b, hidden_b=True, held=looks):
            return sp.shared({"key": "1:east|2:west", "a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "door": dict(looks["1:east"], described=not a), "way_kind": "hidden",
                              "discovery": {"secret": True, "secret_a": True, "secret_b": hidden_b, "covered_a": a, "covered_b": b}}, held)
        self.assertFalse(laid(True, True)["door"].get("described"))
        self.assertTrue(laid(False, False)["door"]["described"])
        for covered, leaf in (((True, False), "slab"), ((False, True), "kit")):
            half = laid(*covered)
            self.assertEqual((half["door"]["leaf"], half["door"]["secret"], half["discovery"]["secret"], half["way_kind"]), (leaf, False, False, "door"))
            self.assertEqual([half["secret_faces"][face]["cover"] for face in ("1:east", "2:west")], ["rocks" if c else "" for c in covered])
            self.assertTrue(all(face["secret"] for face in half["secret_faces"].values()))
        self.assertEqual(laid(False, False, hidden_b=False)["secret_faces"]["1:east"]["cover"], "")
        lone = laid(False, True, held={"2:west": looks["2:west"]})
        self.assertEqual(("secret_faces" in lone, lone["door"]["described"]), (False, False), "the face that shows the door holds none: a secret of both faces")

if __name__ == "__main__":
    unittest.main()

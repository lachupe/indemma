"""Gem studies through the Batch API (tools/gem_study.py; the user, 2026-11-22: "For the studies, I asked you to use the batch API"):
  - prepare gathers a place from a made-up map: the ring on and beside the bed and the rooms its ways reach, the ways out with their
    DOOR / HIDDEN flags and door names, the doors inside, the bed in metres in the world and in the model's frame (the front on the
    main way), the mobs matched by their room lines, the ways in at the bed (a front with no exit on the map is no way in);
  - check passes a study that keeps the rules and names what breaks one: a missing section, a solid wall not said strongly, a gate
    sized as a person's door, a HIDDEN way drawn open, a footprint short of the bed, a year after T.A. 2941, a project word;
  - store's merge puts the review's corrected prompt and spec into section 5 and its section 7 after section 6.

    python3 -m unittest tests.test_gem_study
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

import gem_study  # noqa: E402
from bake.shared import mapxml  # noqa: E402
from bake.shared.mapxml import MapExit, MapRoom  # noqa: E402


def room(rid, name, x, y, exits=(), desc="Words.", contents="", terrain="FIELD", area="Town"):
    ex = tuple(MapExit(d, tuple(to), tuple(flags), tuple(dflags), door) for d, to, flags, dflags, door in exits)
    return MapRoom(rid, name, "s" + rid, terrain, x, y, 0, area, desc, contents, "", "", "", "", "", "", (), (), ex)


def world():
    rooms = [
        room("1", "Before the Gates", 10, -1, [("north", ["2"], ["DOOR"], ["HIDDEN"], None), ("south", ["5"], [], [], None)]),
        room("2", "Under the Gate", 50, 50, [("south", ["1"], ["DOOR"], ["HIDDEN"], None), ("north", ["3"], ["DOOR"], [], "door")],
             contents="A gateguard is standing here.\nA lamp is here.\n", terrain="CITY"),
        room("3", "Square", 50, 51, [("south", ["2"], ["DOOR"], [], "door")]),
        room("4", "Field beside", 12, 0),
        room("5", "Road", 10, -2),
        room("6", "Far field", 20, 0),
    ]
    return {r.id: r for r in rooms}


FOUND = {"bake": {"spaces": {"space:town": {"rooms": ["2", "3"], "footprint": [[10, 0, 0], [11, 0, 0]], "front": "1 north",
                                            "portals": [{"key": "1 north", "at": [10, 0], "by": "front", "front": True},
                                                        {"key": "9 east", "at": [40, 40], "by": "rule"}]},
                             "space:keep": {"rooms": ["6"], "footprint": [[9, 0, 0]], "front": "6 north"}}}}

GOOD_PROMPT = (gem_study.OPENING + ", one object only, isolated on a plain light grey background, seen from the front-left corner. "
               + "A walled hill town of grey stone. " * 30
               + "In the middle of the front wall a great double gate of iron-bound oak, shut, 4.5 m wide and about 5 m high. "
               "The back wall is one unbroken wall with no gate, door, gap or opening of any kind. "
               "The left wall is one unbroken wall with no gate, door, gap or opening of any kind. "
               "The right wall is one unbroken wall with no gate, door, gap or opening of any kind.")


def spec(**opening):
    o = {"kind": "gate", "shut": True, "size": "great", "width": 4.5, "at": None, "exit": "1 north"}
    o.update(opening)
    return {"id": "gem.town", "size": [31.0, 15.0], "height_class": "building",
            "walls": {"left": [], "front": [o], "right": [], "back": []}}


PLACE = {"bed": {"room_for_model": [31.0, 15.0]}, "hidden_at_bed": ["1 north"], "spec": spec()}


def study(prompt=GOOD_PROMPT, the_spec=None, lore="Built by the Dunedain of Arthedain; taken in T.A. 1974."):
    return "\n".join([
        "# Gem study: the Town (a walled hill town)", "", "## 1. The place", "Rooms.", "", "## 2. Legend and lore", lore, "",
        "## 3. Exits and door leaves", "Table.", "", "## 4. Size and fit", "Bed.", "", "## 5. The prompt", "", "```text", prompt, "```", "",
        "```json", json.dumps(the_spec or spec()), "```", "", "**Meshy settings:** meshy-t2.5, target_polycount 24,000.", "",
        "## 6. Open questions", "1. The gate's name. Recommended: read it in the game.", ""])


class Prepare(unittest.TestCase):
    def setUp(self):
        self.rooms = world()

    def test_ring_on_and_beside_the_bed_and_the_rooms_its_ways_reach(self):
        ring = {r["id"]: r for r in gem_study.ring_of(self.rooms, ["2", "3"], [[10, 0], [11, 0]])}
        self.assertEqual(ring["1"]["where"], "beside the bed")
        self.assertEqual(ring["4"]["where"], "beside the bed")
        self.assertNotIn("5", ring)          # two cells away and not reached from the place
        self.assertNotIn("6", ring)
        self.assertEqual(ring["1"]["into_place"]["north"]["door_flags"], ["HIDDEN"])

    def test_ways_out_carry_flags_and_doors_inside_their_names(self):
        out, doors = gem_study.exits_of(self.rooms, ["2", "3"])
        self.assertEqual([(e["key"], e["flags"], e["door_flags"]) for e in out], [("2 south", ["DOOR"], ["HIDDEN"])])
        self.assertEqual(sorted(d["key"] for d in doors), ["2 north", "3 south"])
        self.assertEqual(doors[0]["door"], "door")

    def test_bed_in_metres_turned_to_the_model_frame(self):
        south = gem_study.bed_of([[10, 0], [11, 0]], "S")
        self.assertEqual(south["metres_world"], [32.0, 16.0])
        self.assertEqual(south["room_for_model"], [31.0, 15.0])
        east = gem_study.bed_of([[10, 0], [11, 0]], "E")
        self.assertEqual(east["room_for_model"], [15.0, 31.0])

    def test_mobs_matched_by_their_room_line(self):
        mobs = {"gateguard": {"names": ["A gateguard"], "race": "man", "room": ["A gateguard is standing here."]}}
        self.assertEqual(gem_study.mobs_in(self.rooms, ["2", "3"], mobs)["gateguard"]["rooms"], ["2"])

    def test_ways_in_at_the_bed_and_a_front_with_no_exit(self):
        ways = {w["key"]: w for w in gem_study.ways_in(FOUND, ["space:town", "space:keep"], [[10, 0], [11, 0]], None, self.rooms)}
        self.assertTrue(ways["1 north"]["at_bed"])
        self.assertFalse(ways["9 east"]["at_bed"])
        self.assertFalse(ways["6 north"]["at_bed"])     # room 6 has no north exit: the space's anchor, not a way in

    def test_ways_in_with_no_bed_does_not_crash(self):
        ways = gem_study.ways_in(FOUND, ["space:town"], [], None, self.rooms)
        self.assertTrue(ways and not any(w["at_bed"] for w in ways if w["key"] == "9 east"))

    def test_grow_takes_neighbours_of_the_same_area_up_to_the_limit(self):
        rooms = world()
        rooms["4"] = room("4", "Field beside", 12, 0, [("west", ["5"], [], [], None)], area="Wild")
        rooms["5"] = room("5", "Road", 10, -2, [("east", ["4"], [], [], None), ("south", ["6"], [], [], None)], area="Wild")
        rooms["6"] = room("6", "Far field", 20, 0, area="Wild")
        self.assertEqual(gem_study.grow_rooms(rooms, ["4"], 0), ["4"])
        self.assertEqual(gem_study.grow_rooms(rooms, ["4"], 1), ["4", "5"])
        self.assertEqual(gem_study.grow_rooms(rooms, ["4"], 9), ["4", "5", "6"])
        rooms["6"] = room("6", "Far field", 20, 0, area="Other")
        self.assertEqual(gem_study.grow_rooms(rooms, ["4"], 9), ["4", "5"])        # a room of another area is not taken

    def test_resolve_a_space_takes_its_row_and_the_rows_also(self):
        rows = [{"id": "gem.town", "space": "space:town", "also": ["space:keep"], "cells": [[10, 0], [11, 0]]}]
        place = gem_study.resolve("space:town", rows, FOUND, self.rooms, {})
        self.assertEqual(place["slug"], "town")
        self.assertEqual(place["spaces"], ["space:town", "space:keep"])
        self.assertEqual(place["rooms"], ["2", "3", "6"])
        self.assertEqual(place["cells"], [[10, 0], [11, 0]])

    def test_user_text_carries_every_room_on_a_line(self):
        data = {k: {} for k in ("place", "bed", "ways_in", "hidden_at_bed", "spec", "spec_prompt_lines", "exits", "doors_inside",
                                "mobs", "areas", "lore")}
        data.update(ring=[{"id": "4"}], rooms=[{"id": "2", "description": "Words."}, {"id": "3"}])
        text = gem_study.user_text(data, "2026-11-22")
        self.assertIn("## rooms (2)\n{\"id\": \"2\"", text)


class Check(unittest.TestCase):
    def test_a_study_that_keeps_the_rules_passes(self):
        self.assertEqual(gem_study.check_study(study(), PLACE), [])

    def test_a_missing_section(self):
        text = study().replace("## 4. Size and fit", "## 4. Size")
        self.assertTrue(any("4. Size and fit" in p for p in gem_study.check_study(text, PLACE)))

    def test_a_solid_wall_said_weakly(self):
        prompt = GOOD_PROMPT.replace("The right wall is one unbroken wall with no gate, door, gap or opening of any kind.",
                                     "The right wall has windows.")
        self.assertTrue(any("right wall" in p for p in gem_study.check_study(study(prompt), PLACE)))

    def test_a_gate_sized_as_a_door(self):
        problems = gem_study.check_study(study(the_spec=spec(size="small", width=0.75)), PLACE)
        self.assertTrue(any("never small" in p for p in problems))

    def test_a_hidden_way_drawn_open(self):
        problems = gem_study.check_study(study(the_spec=spec(kind="gap", shut=False)), PLACE)
        self.assertTrue(any("HIDDEN" in p for p in problems))

    def test_a_footprint_short_of_the_bed(self):
        small = spec()
        small["size"] = [19.5, 15.0]
        self.assertTrue(any("footprint x" in p for p in gem_study.check_study(study(the_spec=small), PLACE)))

    def test_a_missing_or_invented_opening(self):
        other = spec(exit="7 west")
        problems = gem_study.check_study(study(the_spec=other), dict(PLACE, hidden_at_bed=[]))
        self.assertTrue(any("no opening for the way in 1 north" in p for p in problems))
        self.assertTrue(any("7 west" in p for p in problems))

    def test_a_hidden_way_may_stay_plain_wall(self):
        solid = spec()
        solid["walls"]["front"] = []
        problems = gem_study.check_spec(solid, PLACE)
        self.assertFalse(any("no opening" in p for p in problems))

    def test_a_way_flagged_hidden_on_its_far_side_only(self):
        rooms = {r.id: r for r in [room("8", "Cave", 0, 0, [("north", ["9"], ["DOOR"], ["HIDDEN"], "crack")]),
                                   room("9", "Behind", 0, 1, [("south", ["8"], ["DOOR"], [], None)])]}
        self.assertTrue(("9", "south") in mapxml.hidden_ways(rooms.values()))
        self.assertTrue(("8", "north") in mapxml.hidden_ways(rooms.values()))

    def test_lore_after_2941_and_project_words(self):
        problems = gem_study.check_study(study(GOOD_PROMPT + " A gem on the gate.", lore="Crowned again in T.A. 3019."), PLACE)
        self.assertTrue(any("3019" in p for p in problems))
        self.assertTrue(any('"gem"' in p for p in problems))

    def test_a_review_needs_a_verdict_and_corrected_blocks(self):
        good = ("## 7. Fable review (2026-11-22)\n\n**Verdict: FIXED**\n\nChanged:\n- the gate widened\n\n### Corrected prompt\n\n```text\n"
                + GOOD_PROMPT + "\n```\n\n### Corrected spec\n\n```json\n" + json.dumps(spec()) + "\n```\n")
        self.assertEqual(gem_study.check_review(good, PLACE), [])
        self.assertTrue(gem_study.check_review(good.replace("**Verdict: FIXED**", "Fine."), PLACE))

    def test_merge_puts_the_corrections_in_section_5(self):
        corrected = GOOD_PROMPT.replace("grey stone", "pale grey stone")
        review = ("## 7. Fable review (2026-11-22)\n\n**Verdict: FIXED**\n\n### Corrected prompt\n\n```text\n" + corrected
                  + "\n```\n\n### Corrected spec\n\n```json\n" + json.dumps(spec(width=5.0)) + "\n```\n")
        text = gem_study.merged(study(), review)
        five = gem_study.section(text, "5. The prompt")
        self.assertIn("pale grey stone", gem_study.block(five, "text"))
        self.assertEqual(json.loads(gem_study.block(five, "json"))["walls"]["front"][0]["width"], 5.0)
        self.assertLess(text.index("## 6. Open questions"), text.index("## 7. Fable review"))
        self.assertNotIn("### Corrected prompt", text)


if __name__ == "__main__":
    unittest.main()

"""Checks the place reading's tools (archive: tasks/place-readings/DESIGN.md (git tag docs-archive-2026-10-21)): tools/place_reading.py's check of a reading
against its bundle (the vocabulary, verbatim quotes, the sun flag over the prose, a row for every way up or down, the
openings), what a program takes from a reading (the `place.runs` rows and the overlay's `sky` and `masonry` lines),
and tools/pandora_place.py's rule 14, `place.runs` (a way along the ground: the far room beside the near one on its
storey, its height kept; the room entered keeps its place; one storey numbered by its middle; the ledge's
conditions), and tools/place_reading_show.py's text sheet (a dump of the game's layout as TODAY, the rooms a layout
stands elsewhere). With the map at hand ($(tools/store_paths.py map), MUME_MAP first) it also holds EVERY stored reading
against today's map, the two variant layers against what the placer writes, and `place` for a place that is no area.

    python3 -m unittest tests/test_place_reading.py
"""
# reads: world
import copy
import json
import os
import subprocess
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)  # the project, for the package bake
import pandora_place as pp  # noqa: E402
import pandora_spaces as ps  # noqa: E402
import place_reading as pr  # noqa: E402
import space_ids  # noqa: E402
import place_reading_show as prs  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)

MAP = store_paths.map_path()
# Stored readings known stale, skipped by test_the_stored_readings_hold until re-read (the place and why).
STALE_READINGS = {
    "antti-s-summer-cottage-near-warrens-874222": "Kept as read, not re-read (the user, 2026-12-05: \"just update anttis cottage checksum, its a legendhome or valinor room, antti is a player\"); its checksum is today's, but the reading has no rows for mm:113304 and mm:113305, which bind again since FIX.915.",
    "a-dark-hall-5452661": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "a-dark-tunnel-5852447": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "abandoned-dwarven-mine-8998838": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "bree-15286448": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "deep-corridor-within-the-mine-4528291": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "deep-in-the-thorns-3136415": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "dense-forest-2527181": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "descending-into-the-depths-4510794": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "dunland-7103648": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "entangled-bushes-12460836": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "entrance-to-a-tunnel-10331412": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "large-farmhouse-5844336": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "log-jam-in-the-anduin-river-9460777": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "michel-delving-4394113": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "ost-in-edhil-648794": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "the-barrow-downs-and-the-old-forest-15856662": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "the-river-bottom-2890247": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "tunnel-end-12660008": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "under-an-archway-9195018": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "winding-narrow-tunnel-3245907": "The new map of 2026-11-25 (nazgum+Faine) changed this place's rooms or ways: re-read it.",
    "underground-stream-15906385": "Laptop pack-1119 (2026-11-19): its map edits changed this place's rooms, so the reading's rooms are not the place's any more. Re-read the place.",
    "a-hollow-ridge-7873421": "MAPEDIT.693/694/699 (batch 6 of 2026-11-14): the Hollow Ridge cave is an instance of its cave rooms, the "
                              "Hidden Pool and the stair, and the stoor village went to an instance of its own, so the reading's rooms "
                              "are not the place's any more. Re-read the place.",
    "dark-entryway-7902471": "Map edits batch 2 (Road to Fornost, 2026-11-14, MAPEDIT.618/620): Gates of a Ruined Castle and the "
                             "Flooded Basement rooms joined the keep, so the reading's rooms are not the place's any more. Re-read the place.",
    "dense-tangled-bushes-8269571": "Map edits batch 2 (2026-11-14, MAPEDIT.631): the ten bush rooms are world rooms again and only "
                                    "the tunnel stays a place, so the reading names rooms the place no longer has. Re-read the place.",
    "entrance-hall-of-a-small-tower-10708311": "Map edits batch 2 (2026-11-14, MAPEDIT.617): 116673 and 116674 joined the small "
                                               "tower's instance, entered from 116672, so the reading misses rooms. Re-read the place.",
    "tharbad-12076435": "Map edits of 2026-11-08 (Tharbad round 2, MAPEDIT.501): the place's bundle changed, so the reading "
                        "misses rooms. Re-read the place.",
    "the-entrance-hall-2508372": "Map edits of 2026-11-07 (second landing): room mume:16283149 is no longer in the place's bundle, "
                                 "so the reading misses it. Re-read the place.",
    "elven-village-1415460": "MAPEDIT.268 (batch 2026-11-01, the user, 2026-10-31): A Wooden House, The Refuge and the Council "
                             "Room (1602-1604) joined the Elven Village instance, so the reading's rooms are not the place's "
                             "any more. Re-read the place.",
    "temple-ruins-9105382": "MAPEDIT.284 (batch 2026-11-01, the user, 2026-10-31): the Burial Crypt rooms joined the Temple Ruins "
                            "instance, so the reading misses rooms the place now has. Re-read the place.",
    "ranger-outpost-4698379": "MAPEDIT.283 (batch 2026-11-01): the room under Ranger Outpost (2163)'s way down (mume:16433962) "
                              "left the outpost for a space of its own, so the reading names a room the place no longer has. "
                              "Re-read the place.",
    "hidden-tunnel-10311124": "MAPEDIT.218 (the user, 2026-10-31: \"this exact room may still be world room\"): Old Ruins 1020 "
                              "(mume:7295594) left the hidden tunnel for the world, so the reading names a room the place no "
                              "longer has. Re-read the place.",
    "entranceway-inside-a-farmhouse-8784039": "MAPEDIT.134 (the user, 2026-10-26: \"this exact room may actually be place in "
                                              "the world\"): 108301 A Garden of Herbs and Flowers (mume:6785199) left the "
                                              "farmhouse for the world, so the reading names a room the place no longer has. Re-read the place.",
    "underground-crypt-9260672": "MAPEDIT.16 (the user, 2026-10-25: \"5704 could be a miniature squezed into northern room with the "
                                 "cleft exit\"): 5704 The Entrance Hall (mume:9229105) left the Last Bridge fortress for its own "
                                 "miniature in 5705, so the reading names a room the place no longer has. Re-read the place.",
    "angmar-12994237": "MAPEDIT.46 (Angmar's citadel roofed, 2026-10-16) changed what the rules find: with found.json "
                       "refreshed the space has 74 rooms, not the reading's 54 (keep:mume:9980602 merged in, two houses "
                       "split out). MAPEDIT.48: check MAPEDIT.46 against the room descriptions (roofs?), then re-read the place.",
    "goblin-town-15758418": "MAPEDIT.75 round 3 (the user, 2026-10-20: \"add 8438 to the noc instance\"): the rules' Goblin-town "
                            "cave (cave:mume:13034223, 8438 Dark Dry Cave, 8439 Behind the Crack) rejected, its 2 rooms now "
                            "drawn with the goblin caves (280 rooms, the reading's 278). Re-read the place.",
    "barren-hillocks-15371851": "MAPEDIT.83 (8e5392ce5): Dol Guldur (patch:mume:12717767, 255 rooms), nested in Barren Hillocks "
                                "by the rules, is now entered at 116618 south > 116244 from Narrow Passage (way_in_of(): a side "
                                "before a way down) instead of 116022's way out only, so the bake draws it in Narrow Passage's "
                                "frame: Barren Hillocks 12 rooms, the reading's 267. Open: whether a way in from the rules' "
                                "parent (115152 Terrace of Treacherous Rock down > 115664) should win; then re-read.",
}
PLACES = {"angmar-mound": space_ids.rekeyed("cave:mume:12206087"), "goblin-slopes": space_ids.rekeyed("patch:mume:12274872"), "catacombs-valley": space_ids.rekeyed("cave:mume:15558782")}


def bundle():
    """A made-up place: a ledge under the sun, a slope up from it, a cave under the ledge."""
    def room(key, name, text, exits, sun="", at=(0, 0, 0)):
        row = {"key": key, "name": name, "terrain": "MOUNTAINS", "description": text, "exits": exits, "map": {"mm": list(at)}}
        if sun:
            row["flags"] = {"sundeath": sun}
        return row
    return {"place": "test", "space": "patch:test", "found": {}, "entered": [
        {"key": "k:out", "name": "Road", "terrain": "ROAD", "exit": "east", "into": "k:ledge", "sun": "SUNDEATH", "head": ""},
        {"key": "k:sky", "name": "Eagle", "terrain": "MOUNTAINS", "exit": "down", "into": "k:slope", "sun": "SUNDEATH", "head": ""}],
        "rooms": [
            room("k:ledge", "Ledge", "A narrow ledge on the cliff. You can hop up to a slope to the east.",
                 {"west": {"to": "k:out", "to_name": "Road", "outside": True}, "up": {"to": "k:slope", "to_name": "Slope", "back": "down"},
                  "down": {"to": "k:cave", "to_name": "Cave", "back": "up"}}, "SUNDEATH", (0, 0, 0)),
            room("k:slope", "Slope", "The scree slope climbs on under the open sky.",
                 {"down": {"to": "k:ledge", "to_name": "Ledge", "back": "up"}}, "SUNDEATH", (1, 0, 0)),
            room("k:cave", "Cave", "A hole in the floor of the ledge drops into this dark cave.",
                 {"up": {"to": "k:ledge", "to_name": "Ledge", "back": "down"}}, "NO_SUNDEATH", (0, -1, 0))]}


def reading():
    return {"summary": "A ledge on a cliff. A slope climbs east of it and a cave lies under it.", "kind": "mountainside",
            "rooms": [
                {"key": "k:ledge", "name": "Ledge", "setting": "outdoor_slope", "made": "natural", "level": 0, "basis": "stated", "quote": "A narrow ledge on the cliff"},
                {"key": "k:slope", "name": "Slope", "setting": "outdoor_slope", "made": "natural", "level": 0, "basis": "stated", "quote": "under the open sky"},
                {"key": "k:cave", "name": "Cave", "setting": "under_rock", "made": "hewn", "level": -1, "basis": "stated", "quote": "this dark cave"}],
            "ways": [
                {"from": "k:ledge", "exit": "up", "to": "k:slope", "run": "along", "bearing": "east", "bearing_by": "text", "rise": "step", "basis": "stated",
                 "quote": "hop up to a slope to the east"},
                {"from": "k:cave", "exit": "up", "to": "k:ledge", "run": "over", "bearing": "", "bearing_by": "", "rise": "storey", "basis": "stated",
                 "quote": "A hole in the floor"}],
            "levels": {"arrangement": "mixed", "direction": "east", "evidence": ["hop up to a slope to the east"]},
            "openings": [{"room": "k:ledge", "exit": "west", "to": "Road", "what": "the road"},
                         {"room": "k:slope", "exit": "", "to": "Eagle", "what": "dropped by an eagle"}],
            "doubts": []}


class Check(unittest.TestCase):
    def problems(self, change):
        read = reading()
        change(read)
        return pr.check(bundle(), read)

    def test_a_good_reading_passes(self):
        self.assertEqual(pr.check(bundle(), reading()), [])

    def test_a_quote_is_copied_from_its_room(self):
        found = self.problems(lambda r: r["rooms"][1].update(quote="under the wide sky"))
        self.assertTrue(any("is not in the room's text" in p for p in found), found)
        found = self.problems(lambda r: r["ways"][0].update(quote="this dark cave"))        # another room's words
        self.assertTrue(any("is not in the room's text" in p for p in found), found)
        self.assertEqual(self.problems(lambda r: r["rooms"][1].update(basis="context", quote="flag:SUNDEATH")), [])
        self.assertTrue(self.problems(lambda r: r["rooms"][1].update(basis="context", quote="it looks open")))

    def test_the_sun_flag_wins(self):
        found = self.problems(lambda r: r["rooms"][0].update(setting="under_rock"))
        self.assertTrue(any("SUNDEATH" in p and "under the sky" in p for p in found), found)
        found = self.problems(lambda r: r["rooms"][2].update(setting="outdoor_level"))
        self.assertTrue(any("NO_SUNDEATH" in p for p in found), found)
        self.assertEqual(self.problems(lambda r: r["rooms"][2].update(setting="ravine")), [])   # sunless and open above

    def test_every_room_and_every_way(self):
        self.assertTrue(any("one row for every room" in p for p in self.problems(lambda r: r["rooms"].pop())))
        found = self.problems(lambda r: r["ways"].pop())
        self.assertTrue(any("no row for the way" in p and "Cave" in p for p in found), found)
        found = self.problems(lambda r: r["ways"][0].update(to="k:cave"))
        self.assertTrue(any("no such exit" in p for p in found), found)
        found = self.problems(lambda r: r["rooms"][2].update(level=1))
        self.assertTrue(any("do not go the way of the exit" in p for p in found), found)

    def test_a_bearing_says_where_it_comes_from(self):
        self.assertTrue(self.problems(lambda r: r["ways"][0].update(bearing_by="")))
        self.assertTrue(self.problems(lambda r: r["ways"][1].update(bearing="north", bearing_by="text")))    # a way over has none
        self.assertEqual(self.problems(lambda r: r["ways"][0].update(bearing_by="map")), [])                 # the sheet draws it east
        found = self.problems(lambda r: r["ways"][0].update(bearing="north", bearing_by="map"))
        self.assertTrue(any("MMapper's sheet draws" in p for p in found), found)

    def test_openings(self):
        self.assertTrue(any("the way west out of Ledge is missing" in p for p in self.problems(lambda r: r["openings"].pop(0))))
        self.assertTrue(any("no way back, is missing" in p for p in self.problems(lambda r: r["openings"].pop(1))))


class Partial(unittest.TestCase):
    """A reading still being written (a large place's, in sittings): what is there is held, what is not is no problem."""

    def part(self, rooms, **more):
        read = reading()
        out = {"rooms": read["rooms"][:rooms]}
        out.update({k: read[k] for k in more.get("keep", ())})
        return out, read

    def test_the_first_rooms_alone_pass(self):
        for rooms in (0, 1, 2, 3):
            part, read = self.part(rooms)
            part["ways"] = read["ways"][:max(0, rooms - 1)]     # the ways between the rooms written
            self.assertEqual(pr.check(bundle(), part, partial=True), [], rooms)

    def test_a_whole_check_still_refuses_it(self):
        part, _ = self.part(2)
        self.assertTrue(pr.check(bundle(), part))
        part, read = self.part(2, keep=("summary", "kind", "levels", "openings", "doubts"))
        part["ways"] = read["ways"][:1]
        self.assertTrue(any("one row for every room" in p for p in pr.check(bundle(), part)))

    def test_a_written_row_is_held_as_in_a_whole_reading(self):
        part, _ = self.part(2)
        part["rooms"][1]["quote"] = "under an open sky"
        self.assertTrue(any("is not in the room's text" in p for p in pr.check(bundle(), part, partial=True)))
        part, _ = self.part(1)
        part["rooms"][0]["setting"] = "under_rock"
        self.assertTrue(any("SUNDEATH" in p for p in pr.check(bundle(), part, partial=True)))

    def test_the_rooms_come_in_the_bundles_order(self):
        part, read = self.part(0)
        part["rooms"] = [read["rooms"][0], read["rooms"][2]]        # a part of a place cut by connection: not the first rooms
        part["ways"] = read["ways"][1:]
        self.assertEqual(pr.check(bundle(), part, partial=True), [])
        for rooms in ([read["rooms"][2], read["rooms"][0]], [read["rooms"][0], read["rooms"][0]]):
            part["rooms"] = rooms
            self.assertTrue(any("each once, in its order" in p for p in pr.check(bundle(), part, partial=True)))

    def test_a_way_is_owed_once_both_rooms_are_written(self):
        part, read = self.part(1)
        self.assertEqual(pr.check(bundle(), part, partial=True), [])
        part, read = self.part(2)
        part["ways"] = []
        self.assertTrue(any("no row for the way up from Ledge" in p for p in pr.check(bundle(), part, partial=True)))
        part["ways"] = read["ways"]
        self.assertTrue(any("once both its rooms are" in p for p in pr.check(bundle(), part, partial=True)))
        part["ways"] = read["ways"][:1]
        self.assertEqual(pr.check(bundle(), part, partial=True), [])

    def test_openings_are_owed_for_the_rooms_written_once_listed(self):
        part, read = self.part(1)
        part["openings"] = []
        self.assertTrue(any("the way west out of Ledge" in p for p in pr.check(bundle(), part, partial=True)))
        part["openings"] = read["openings"][:1]
        self.assertEqual(pr.check(bundle(), part, partial=True), [])

    def test_the_whole_reading_passes_both_ways(self):
        self.assertEqual(pr.check(bundle(), reading(), partial=True), [])
        self.assertEqual(pr.check(bundle(), reading()), [])


class Derived(unittest.TestCase):
    def test_the_hash_is_the_places_facts(self):
        plain, second = bundle(), bundle()
        second["rooms"][0]["reading"] = {"summary": "a ledge", "sky": ["open", "context"]}
        self.assertEqual(pr.bundle_hash(plain), pr.bundle_hash(second), "a single room's stored reading is a second opinion, no fact")
        second["rooms"][0]["description"] += " A cairn stands here."
        self.assertNotEqual(pr.bundle_hash(plain), pr.bundle_hash(second), "a room's text is")

    def test_runs_are_the_ways_along_the_ground(self):
        rows = pr.runs_of(reading())
        self.assertEqual([(r["from"], r["exit"], r["to"], r.get("bearing"), r.get("rise")) for r in rows], [("k:ledge", "u", "k:slope", "e", 2.3)])
        read = reading()
        read["ways"][0].update(bearing_by="map", rise="storey")
        row = pr.runs_of(read)[0]
        self.assertNotIn("bearing", row)        # a bearing only the map gives is the placer's to take from the sheet
        self.assertNotIn("rise", row)           # and a storey keeps the map's height

    def test_the_layer_says_what_the_client_does_not(self):
        read = dict(reading(), prompt="pr-1")
        rooms, table = pr.layer_of(read, {"k:ledge": "open", "k:slope": "underground", "k:cave": "underground"})
        self.assertEqual({k: {f: v for f, v in e.items() if f != "note"} for k, e in rooms.items()},
                         {"k:slope": {"sky": "open"}, "k:cave": {"masonry": "worked"}})
        self.assertEqual([row["changes"] for row in table], [False, True, False])
        hut = dict(read, rooms=[dict(read["rooms"][0], setting="indoors", made="built")] + read["rooms"][1:])
        self.assertNotIn("masonry", pr.layer_of(hut, {"k:ledge": "roofed"})[0].get("k:ledge", {}), "a built room under a roof may be timber: no family of rock")
        rooms, _ = pr.layer_of(read)            # no dump of today: every room says its sky
        self.assertEqual(sorted(k for k, e in rooms.items() if "sky" in e), ["k:cave", "k:ledge", "k:slope"])


def made(rows, entrance=1, **more):
    """A made-up area for the placer: rows of (id, name, MMapper cell, exits, Pandora x, y, z)."""
    rooms, found = {}, {}
    for i, name, cell, exits, at in rows:
        rooms[i] = {"name": name, "x": cell[0], "y": cell[1], "z": 0, "area": "T", "terrain": "MOUNTAINS",
                    "exs": {d: [t] for d, t in exits.items()}, "xf": {}}
        found[i] = {"pd": 900 + i, "conf": "high", "method": "seed", "pd_at": list(at)}
    return pp.Placement(rooms, [row[0] for row in rows], found, o=(0, 0), z_ref=0, entrance=entrance, pieces="verbatim", lines="none", **more)


# A path of two rooms, a slope stacked over the second (Pandora: the same cell, a storey up; MMapper: east of it), a
# summit a storey over the slope, north of it.
HILL = [(1, "Path", (0, 0), {"e": 2}, (0, 0, 0)), (2, "Path End", (1, 0), {"w": 1, "u": 3}, (2, 0, 0)),
        (3, "Slope", (2, 0), {"d": 2, "n": 4}, (2, 0, 2)), (4, "Summit", (2, 1), {"s": 3}, (2, 2, 2))]


class Runs(unittest.TestCase):
    def test_stacked_without_a_run(self):
        p = made(HILL)
        self.assertEqual(p.kind(2, "u", 3), "stacked")
        self.assertEqual(p.point[3], (1.0, 0.0, 1))

    def test_a_run_stands_the_far_room_beside_its_height_kept(self):
        p = made(HILL, runs=[(2, "u", 3, "e", None, None, "the text")])
        self.assertEqual((p.point[3], p.point[4]), ((2.0, 0.0, 0), (2.0, 1.0, 0)))      # the slope and the summit behind it
        self.assertAlmostEqual(p.elevation[3], 4.6)
        self.assertAlmostEqual(p.elevation[4], 4.6)
        self.assertEqual(p.kind(2, "u", 3), "ramp")
        self.assertEqual(p.ledge(2, "u", 3), (2, 3, p.elevation[3]))
        self.assertEqual((p.ran[0]["behind"], p.ran[0]["bearing_by"], len(p.ran[0]["rooms"])), (True, "the area", 2))
        self.assertFalse(p.clashes())

    def test_unsaid_the_bearing_is_mmappers_side(self):
        p = made(HILL, runs=[(2, "u", 3, None, None, None, "")])
        self.assertEqual((p.ran[0]["bearing"], p.ran[0]["bearing_by"]), ("e", "MMapper's sheet"))
        rows = copy.deepcopy(HILL)
        rows[2] = (3, "Slope", (3, 2), {"d": 2, "n": 4}, (2, 0, 2))       # MMapper draws it nowhere beside
        with self.assertRaises(SystemExit):
            made(rows, runs=[(2, "u", 3, None, None, None, "")])

    def test_a_rise_the_text_says(self):
        p = made(HILL, runs=[(2, "u", 3, "e", 2.3, None, "a hop")])
        self.assertAlmostEqual(p.elevation[3], 2.3)

    def test_the_room_entered_keeps_its_place(self):
        p = made(HILL, entrance=3, runs=[(2, "u", 3, "e", None, None, "")])
        self.assertEqual(p.point[3][:2], (1.0, 0.0))                        # the slope is the way in: it stays on its cell
        self.assertEqual((p.point[2][:2], p.point[1][:2]), ((0.0, 0.0), (-1.0, 0.0)))   # the path moves west, onto its storey
        self.assertEqual({at[2] for at in p.point.values()}, {0})          # one storey now, numbered by its middle
        self.assertAlmostEqual(p.elevation[2] - p.elevation[3], -4.6)
        self.assertFalse(p.ran[0]["behind"])

    def test_one_storey_is_numbered_by_its_middle(self):
        rows = HILL + [(5, "Peak", (3, 1), {"d": 4}, (2, 2, 6))]
        rows[3] = (4, "Summit", (2, 1), {"s": 3, "u": 5}, (2, 2, 2))
        p = made(rows, runs=[(2, "u", 3, "e", None, None, ""), (4, "u", 5, "e", None, None, "")])
        self.assertEqual({at[2] for at in p.point.values()}, {1})
        self.assertEqual([round(p.elevation[m], 1) for m in (1, 3, 5)], [-4.6, 0.0, 9.2])      # 0, 4.6 and 13.8 over the path

    def test_a_run_into_another_room_is_refused(self):
        rows = HILL + [(6, "Rock", (2, 0), {}, (4, 0, 0))]
        with self.assertRaises(SystemExit) as raised:
            made(rows, runs=[(2, "u", 3, "e", None, None, "")])
        self.assertIn("would stand in Rock", str(raised.exception))

    def test_no_ledge_across_an_exit_along_the_ground(self):
        rows = copy.deepcopy(HILL)
        rows[1] = (2, "Path End", (1, 0), {"w": 1, "u": 3, "e": 3}, (2, 0, 0))
        p = made(rows, runs=[(2, "u", 3, "e", None, None, "")])
        self.assertIsNone(p.ledge(2, "u", 3))

    def test_the_refusals(self):
        area = {"ok": True, "kind": "local_space", "draft": True}
        run = {"from": "a", "exit": "u", "to": "b"}
        self.assertEqual(pp.refusal("t", {"place": {"runs": [run]}}, area, True), "")
        self.assertIn("place.runs goes without place.heights", pp.refusal("t", {"place": {"runs": [run], "heights": "stated"}}, area, True))
        self.assertIn("place.runs is a list", pp.refusal("t", {"place": {"runs": [dict(run, exit="n")]}}, area, True))
        self.assertIn("place.runs is a list", pp.refusal("t", {"place": {"runs": [dict(run, bearing="up")]}}, area, True))
        self.assertEqual(pp.refusal("t", {"place": {"runs": [run], "slopes": True}}, area, True), "")
        self.assertIn("place.slopes needs", pp.refusal("t", {"place": {"slopes": True}}, area, True))


class TextSheet(unittest.TestCase):
    """tools/place_reading_show.py --text: TODAY from the game's dump, and what a layout moves."""

    def setUp(self):
        self.mm, self.keys, _, _ = ps.synthetic()
        self.members = [1, 2, 3, 4]

    def test_today_is_the_games_layout_where_the_dump_has_it(self):
        rooms = {self.keys[m]: {"at": [m, 0], "storey": 0 if m < 3 else -1, "size": [1, 1], "elevation": 0.0, "sky": "underground"} for m in self.members}
        today = prs.today_layout(self.mm, self.keys, self.members, rooms)
        self.assertEqual(today.point[3], (3.0, 0.0, -1))
        del rooms[self.keys[4]]["at"]
        self.assertIsNone(prs.today_layout(self.mm, self.keys, self.members, rooms), "a dump of skies alone says no layout")
        self.assertIsNone(prs.today_layout(self.mm, self.keys, self.members, None))

    def test_moved_lays_the_two_over_each_other_first(self):
        a = ps.shape(self.mm, self.members, {1: (0, 0, 0), 2: (1, 0, 0), 3: (1, 0, -1), 4: (2, 0, -1)})
        b = ps.shape(self.mm, self.members, {1: (10, 5, 1), 2: (11, 5, 1), 3: (11, 4, 1), 4: (12, 5, 0)})
        b.elevation[3] = -4.6
        rows = prs.moved(a, b)          # the frame's origin and the storeys' numbers are free: 1, 2 and 4 agree
        self.assertEqual(rows, [(3, 0.0, -1.0, 1, 0.0)], "the room under the shaft head now beside it, on its storey, its height kept")
        self.assertEqual(prs.moved(a, a), [])


MATCH = os.path.join(ROOT, "data", "world", "pandora_match.json")


@unittest.skipUnless(os.path.exists(MAP), "no map at %s" % MAP)
@unittest.skipUnless(os.path.exists(MATCH), "needs the world's pandora_match.json (step 1m's, in the world pack)")
class OnTheMap(unittest.TestCase):
    def test_the_stored_readings_hold(self):
        a = type("A", (), {"map": MAP, "found": os.path.join(ROOT, "data", "overlays", "found.json"),
                           "match": MATCH})()
        mm, keys, index, found, match = pr.loaded(a)
        stored = pr.stored_of(pr.READINGS)
        places = {name[:-5]: store_paths.read_json(os.path.join(pr.PLACES, name))["space"] for name in sorted(os.listdir(pr.PLACES))
                  if name.endswith(".json") and not name.endswith(".place.json")}
        self.assertEqual({place: places.get(place) for place in PLACES}, PLACES)
        self.assertEqual(len(set(places.values())), len(places), "one reading a space")
        self.assertLessEqual(set(STALE_READINGS), set(places), "a place in STALE_READINGS has no reading")
        # Every place is checked (a subtest each), so one stale reading does not hide the others behind it.
        for place, space in places.items():
            read = store_paths.read_json(os.path.join(pr.PLACES, "%s.json" % place))
            data = pr.bundle(mm, keys, index, found, match, stored, space, place)
            problems = pr.check(data, {k: read[k] for k in ("summary", "kind", "rooms", "ways", "levels", "openings", "doubts")})
            if read["bundle_hash"] != pr.bundle_hash(data):
                problems.append("the place's rooms changed since it was read (bundle_hash)")
            if (read["prompt"], read["space"]) != (pr.prompt_version(), space):
                problems.append("prompt/space %s, not %s" % ((read["prompt"], read["space"]), (pr.prompt_version(), space)))
            with self.subTest(place=place):
                if place in STALE_READINGS:
                    self.assertTrue(problems, "%s holds again: take it out of STALE_READINGS" % place)
                    print("test_place_reading: %s skipped, stale: %s" % (place, STALE_READINGS[place]), file=sys.stderr)
                    continue
                self.assertEqual(problems, [], place)

    def test_restamp_rewrites_only_a_stale_hash_of_a_reading_that_still_checks(self):
        import shutil
        import tempfile
        a = type("A", (), {"map": MAP, "found": os.path.join(ROOT, "data", "overlays", "found.json"),
                           "match": MATCH})()
        world = pr.loaded(a)
        with tempfile.TemporaryDirectory() as folder:
            for place in ("farm-house-11588525", "an-untidy-kitchen-625429"):
                shutil.copy(os.path.join(pr.PLACES, place + ".json"), folder)
            path = os.path.join(folder, "farm-house-11588525.json")
            with open(path, encoding="utf-8") as handle:
                good = handle.read()
            hash_now = store_paths.read_json(path)["bundle_hash"]
            with open(path, "w", encoding="utf-8") as handle:
                handle.write(good.replace(hash_now, "000000000000"))
            self.assertEqual(pr.restamp(world, folder, pr.READINGS, False), ([("farm-house-11588525", "000000000000", hash_now)], [], 1))
            with open(path, encoding="utf-8") as handle:
                self.assertIn("000000000000", handle.read(), "--list writes nothing")
            pr.restamp(world, folder, pr.READINGS, True)
            with open(path, encoding="utf-8") as handle:
                self.assertEqual(handle.read(), good, "only the hash's characters are rewritten")
            # A reading that no longer fits its place is left and listed: here, one room's row taken away.
            broken = store_paths.read_json(path)
            broken["rooms"] = broken["rooms"][:1]
            broken["bundle_hash"] = "000000000000"
            with open(path, "w", encoding="utf-8") as handle:
                json.dump(broken, handle)
            restamped, failed, same = pr.restamp(world, folder, pr.READINGS, True)
            self.assertEqual((restamped, [place for place, problems in failed], same), ([], ["farm-house-11588525"], 1))
            self.assertEqual(store_paths.read_json(path)["bundle_hash"], "000000000000")

    def test_the_variant_layers_are_what_the_placer_writes(self):
        for area in ("goblin-slopes", "catacombs-valley"):
            done = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "pandora_place.py"), "--map=" + MAP, "--area=" + area, "--draft",
                                   "--place=" + os.path.join(pr.PLACES, "%s.place.json" % area),
                                   "--out=" + os.path.join(ROOT, "tests", "fixtures", "pandora_%s.runs.json" % area), "--check"],
                                  capture_output=True, text=True)
            self.assertEqual(done.returncode, 0, done.stderr)
            with open(os.path.join(ROOT, "tests", "fixtures", "pandora_%s.runs.json" % area), encoding="utf-8") as handle:
                layer = json.load(handle)
            numbers = layer["pandora"]["areas"][area]
            self.assertFalse(numbers["clashes"])
            self.assertNotIn("heights", layer["spaces"][numbers["space"]])
            placed = [key for key, row in layer["rooms"].items() if "position" in row]
            self.assertTrue(all("elevation" in layer["rooms"][key] and abs(layer["rooms"][key]["elevation"]) <= 9.2 for key in placed))
            self.assertEqual(sum(1 for key in placed if "climb" in layer["rooms"][key]), sum(1 for row in numbers["runs"] if "ledge" in row))
        self.assertEqual(numbers["storey_range"], [1, 2])

    def place(self, *more):
        out = os.path.join(self.scratch.name, "layer.json")
        done = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "place_reading.py"), "place", "--map=" + MAP, "--out=" + out] + list(more),
                              capture_output=True, text=True)
        return done, (store_paths.read_json(out) if os.path.exists(out) and done.returncode != 1 else None)

    def setUp(self):
        import tempfile
        self.scratch = tempfile.TemporaryDirectory()
        self.addCleanup(self.scratch.cleanup)

    def test_place_for_the_mine(self):
        """The mine under the Rocky Hills: three ways up, each with its side in the text. A Pandora area since 2026-10-07
        (the proposal was applied: data/world/pandora_areas.json), so `place` runs on that area."""
        done, layer = self.place("--place=mine-entrance-6255226")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        numbers = layer["pandora"]["areas"]["mine-entrance-6255226"]
        self.assertEqual((numbers["space"], numbers["rooms"], len(numbers["runs"]), numbers["storey_range"]), (space_ids.rekeyed("cave:mume:6255226"), 10, 3, [0, 0]))
        self.assertEqual([row["bearing"] for row in numbers["runs"]], ["north"] * 3)
        self.assertTrue(all("ledge" in row for row in numbers["runs"]))
        self.assertFalse(numbers["clashes"] or numbers["lines"])
        self.assertNotIn("heights", layer["spaces"][space_ids.rekeyed("cave:mume:6255226")])

    def test_place_for_a_place_that_is_no_area(self):
        """The hollow under the burned forest: one way up along the ground, and no Pandora area (the mine was this
        test's place until it became an area on 2026-10-07)."""
        done, layer = self.place("--place=burned-forest-4862538")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        numbers = layer["pandora"]["areas"]["burned-forest-4862538"]
        self.assertEqual((numbers["space"], numbers["rooms"], len(numbers["runs"]), numbers["storey_range"]), (space_ids.rekeyed("patch:mume:4862538"), 9, 1, [0, 0]))
        self.assertEqual([row["bearing"] for row in numbers["runs"]], ["north"])
        self.assertTrue(all("ledge" in row for row in numbers["runs"]))
        self.assertFalse(numbers["clashes"] or numbers["lines"])
        self.assertNotIn("heights", layer["spaces"][space_ids.rekeyed("patch:mume:4862538")])
        done, flat = self.place("--place=burned-forest-4862538", "--no-runs")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertNotIn("runs", flat["pandora"]["areas"]["burned-forest-4862538"])
        self.assertEqual(flat["pandora"]["areas"]["burned-forest-4862538"]["storey_range"], [-1, 0])

    def test_place_says_the_placers_refusal(self):
        """The Dwarven hall: one of derive's four rows would stand a room in another; with the three of its variant it places."""
        done, layer = self.place("--place=sloping-corridor-11747211")
        self.assertEqual(done.returncode, 1)
        self.assertIn("REFUSED by the placer: place.runs:", done.stdout)
        self.assertIsNone(layer)
        done, layer = self.place("--place=sloping-corridor-11747211", "--hand=" + os.path.join(pr.PLACES, "sloping-corridor-11747211.place.json"))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(len(layer["pandora"]["areas"]["sloping-corridor-11747211"]["runs"]), 3)

    def test_place_on_an_area_is_the_placers_variant(self):
        done, layer = self.place("--place=catacombs-valley", "--hand=" + os.path.join(pr.PLACES, "catacombs-valley.place.json"))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        fixture = store_paths.read_json(os.path.join(ROOT, "tests", "fixtures", "pandora_catacombs-valley.runs.json"))
        self.assertEqual(layer["rooms"], fixture["rooms"])
        self.assertEqual(layer["spaces"], fixture["spaces"])


if __name__ == "__main__":
    unittest.main()

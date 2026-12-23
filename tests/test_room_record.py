"""tools/room_record.py: the four verdicts on a made-up room, determinism, the census, and the join of the real files.

    python3 -m unittest tests.test_room_record

The real-file class skips where the baked outputs (heights.json) are not in this checkout or the main one.
"""
# reads: world
from __future__ import annotations

import collections
import gzip
import os
import sys
import tempfile
import types
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

import room_notes as rn  # noqa: E402
import room_record as rr  # noqa: E402


def made_up():
    """One room: a lamp drawn as read, a banner drawn as a plain one, a fence never drawn, a west cliff drawn as a slope."""
    rows = {"key": "mume:1", "text_hash": "h", "verdicts": {}, "rises": [], "exits": {}, "features": [],
            "props": [{"kind": "lamp", "what": "lamp post", "where": "north", "e": "a lamp"},
                      {"kind": "banner", "what": "banner with a black dragon", "where": "east", "e": "a banner"},
                      {"kind": "fence", "what": "a fence", "where": "south", "e": "a fence"}]}
    sd = {"key": "mume:1", "sides": [{"side": "west", "kind": "sheer_cliff", "where": "here", "basis": "stated", "quote": "cliff west"}],
          "features": []}
    props = {"baked_props": [
        {"prop": "lamp post", "evidence": 'reading: lamp "a lamp" [rr-7]', "material": "iron"},
        {"prop": "banner@east", "evidence": 'reading: banner "a banner" [rr-7]', "material": "cloth"}]}
    src = types.SimpleNamespace(
        mm={1: {"name": "Test", "server": "1", "area": "Made Up", "terrain": "FIELD", "load": []}},
        rr={"mume:1": ("made-up", rows)}, sd={"mume:1": sd}, pr={}, special={}, props={"mume:1": props},
        layers={}, heights={"1": {"sides": "FFFS", "floor": 1.0}}, doors={}, edges_by_room={}, features_by_id={},
        space_of={}, fronts={}, landmarks={})
    return src


def states(record):
    return {i["what"]: i["drawn"]["state"] for items in record["groups"].values() for i in items}


class MadeUp(unittest.TestCase):
    def test_the_four_states(self):
        got = states(rr.build_record(made_up(), 1, "mume:1"))
        self.assertEqual(got["lamp post (north)"], "drawn")
        self.assertEqual(got["banner with a black dragon (east)"], "generic")
        self.assertEqual(got["a fence (south)"], "missing")
        self.assertEqual(got["sheer_cliff west"], "disagree")

    def test_a_walked_side_agrees_at_steep_and_a_closed_one_does_not(self):
        """Exits decide passage: a gorge or cliff side with a walked exit agrees drawn S or T; without an exit it is still wrong."""
        import room_record_checks as chk
        way = {"a": "1", "b": "2", "dir_a": "west", "dir_b": "east", "exit_a": True, "exit_b": True}
        ctx = types.SimpleNamespace(letter=lambda side: "S", face=lambda side: "", walked=None)
        for kind in ("gorge", "sheer_cliff", "steep_slope", "chasm"):
            row = {"side": "west", "kind": kind, "where": "here"}
            ctx.walked = lambda side: True
            got = chk.side_row(ctx, row)[1]
            # a cliff the exit crosses agrees, drawn as the slope: the card says it stands in, never that a cliff is drawn (FIX.499)
            self.assertEqual((got["state"], got.get("as")), ("drawn", None) if kind == "steep_slope" else ("generic", "slope"), kind)
            ctx.walked = lambda side: False
            self.assertEqual(chk.side_row(ctx, row)[1]["state"], "disagree", kind)
        real = chk.Ctx.walked(types.SimpleNamespace(id="1", edge_rows=[{"dir": "west", "edge": way}]), "west")
        self.assertTrue(real)
        self.assertFalse(chk.Ctx.walked(types.SimpleNamespace(id="1", edge_rows=[{"dir": "west", "edge": dict(way, exit_a=False)}]), "west"))

    def test_uncut_walls_in_a_kit_disagree_unless_words_say_cut(self):
        """FIX.476: walls the room's own words say are rock as found, in any wall kit, disagree; a word of cutting keeps the kit."""
        import room_record_checks as chk
        kit = {"edge": {"a": "1", "kit_a": {"kit": "cut_rock"}}}
        mat = {"walls": "living_rock", "how": {"walls": "stated"}}
        ctx = types.SimpleNamespace(id="1", edge_rows=[kit], desc="The uneven walls drip.")
        self.assertEqual(chk.material_state(ctx, "", mat)["value"], "living_rock→kit")
        ctx.desc = "The walls were hewn by dwarves."
        self.assertEqual(chk.material_state(ctx, "", mat)["state"], "drawn")
        ctx.desc, ctx.edge_rows = "The uneven walls drip.", []
        self.assertEqual(chk.material_state(ctx, "", mat)["state"], "drawn")

    def test_a_natural_cave_drawn_built_disagrees(self):
        """FIX.482: a room the map calls INDOORS that its name or reading makes a natural cave is rock; a face of worked stone
        disagrees, and words of building keep it a building."""
        import room_record_checks as chk
        from readings_materials import natural_cave
        cave = {"name": "A Small Cave", "desc": "A narrow crack in the hill.", "terrain": "INDOORS"}
        self.assertIsNotNone(natural_cave(cave))
        self.assertIsNone(natural_cave(dict(cave, desc="Its walls were hewn by dwarves.")))
        self.assertIsNone(natural_cave(dict(cave, terrain="CAVERN")))     # the terrain draws a cavern's rock already
        self.assertIsNone(natural_cave({"name": "Ruined Prison", "desc": "", "terrain": "INDOORS"},
                                       {"features": [["place", "kind", "cave", "stated", "a cave"]]}))
        self.assertIsNotNone(natural_cave({"name": "Animal Pit", "desc": "", "terrain": "INDOORS"},
                                          {"features": [["place", "kind", "cave", "stated", "a cave"]]}))
        self.assertIsNone(natural_cave({"name": "Animal Pit", "desc": "", "terrain": "INDOORS"},
                                       {"features": [["place", "kind", "cave", "guess", ""]]}))
        tunnel = {"name": "An Earth Tunnel", "desc": "Water drips from the walls.", "terrain": "INDOORS"}
        self.assertIsNotNone(natural_cave(tunnel))      # a tunnel is built only where its words say who dug it
        self.assertIsNone(natural_cave(tunnel, {"features": [["provenance", "built_by", "dwarven", "stated", "a dwarven mine"]]}))
        built = {"edge": {"a": "1", "kit_a": {"family": "worked"}}}
        rock = {"edge": {"a": "1", "kit_a": {"family": "natural"}}}
        ctx = types.SimpleNamespace(id="1", edge_rows=[rock, built], overlay=lambda name: {})
        self.assertEqual(chk.cave_state(ctx)["value"], "cave→built")
        ctx.overlay = lambda name: {"masonry": "hewn"} if name == "places" else {}   # a place reading quotes it hewn
        self.assertEqual(chk.cave_state(ctx)["state"], "drawn")
        self.assertEqual(chk.cave_state(types.SimpleNamespace(id="1", edge_rows=[rock], overlay=lambda name: {}))["state"], "drawn")
        self.assertIsNone(natural_cave({"name": "A Tunnel", "desc": "Cut from the same smooth granite.", "terrain": "INDOORS"}))

    def test_rock_and_gully_walls_are_rock_not_built(self):
        import room_record_checks as chk
        for phrase in ("rock walls", "a gully wall", "the walls that make up the banks", "walls of the gorge"):
            self.assertEqual(chk.word_class(chk.BLOCKED_CLASS, phrase), "rock", phrase)
            self.assertEqual(chk.blocked_state("C", phrase)["state"], "drawn", phrase)
        for phrase in ("a high wall", "a dry stone wall", "stone wall"):   # masonry: built, never rock
            self.assertEqual(chk.word_class(chk.BLOCKED_CLASS, phrase), "built", phrase)

    def test_a_cliff_letter_counts_drawn_only_where_the_land_steps(self):
        """FIX.499: a side the words call a cliff with the letter C is drawn only where the final land steps across it (4 of 5
        points); a face at fewer points stands in as a low face; flat land is missing, whatever the letter says."""
        import room_record_checks as chk
        row = {"side": "north", "kind": "sheer_cliff", "where": "here"}
        for land, state in (((5, 7.4), "drawn"), ((2, 3.0), "generic"), ((0, 0.0), "missing"), (None, "drawn")):
            ctx = types.SimpleNamespace(letter=lambda side: "C", face=lambda side: "R", walked=lambda side: False, heights={},
                                        land_face=lambda side, land=land: land)
            self.assertEqual(chk.side_row(ctx, row)[1]["state"], state, land)

    def test_a_landform_the_land_draws_is_checked_on_the_land(self):
        """FIX.499: a cliff foot needs a face on some side; a summit stands above every room beside it, a hollow below every one."""
        import room_record_checks as chk
        flat = types.SimpleNamespace(sides="CSFF", land_face=lambda side: (0, 0.0), land_floors=lambda: (5.0, [4.0, 6.0]))
        self.assertEqual(chk.landform_state(flat, "cliff_foot")["state"], "missing")
        self.assertEqual(chk.landform_state(flat, "summit")["state"], "missing")
        self.assertEqual(chk.landform_state(flat, "hollow")["state"], "missing")
        face = types.SimpleNamespace(sides="CSFF", land_face=lambda side: (5, 7.0) if side == "north" else (0, 0.0),
                                     land_floors=lambda: (5.0, [3.0, 4.0]))
        self.assertEqual(chk.landform_state(face, "cliff_top")["state"], "drawn")
        low = types.SimpleNamespace(sides="CSFF", land_face=lambda side: (2, 3.0) if side == "north" else (0, 0.0))
        self.assertEqual(chk.landform_state(low, "cliff_foot")["as"], "low face")
        self.assertEqual(chk.landform_state(face, "summit")["state"], "drawn")
        self.assertIsNone(chk.landform_state(face, "valley_floor"))

    def test_a_hobbits_home_seen_through_its_doorway_is_drawn_on_flat_land(self):
        import room_record_checks as chk
        door = {"dir": "north", "edge": {"doorway": {"file": "gate"}}}
        for way, side, seen, state in ((door, "north", "a hobbit hole built into the ground", "drawn"), (door, "north", "a low ridge", "missing"),
                                       (door, "south", "a hobbit hole", "missing"), ({"dir": "north", "edge": {}}, "north", "a hobbit hole", "missing")):
            ctx = types.SimpleNamespace(edge_rows=[way], letter=lambda side: "F")
            self.assertEqual(chk.exit_field(ctx, side, "seen", seen)[1]["state"], state, (side, seen))

    def test_a_mob_is_never_missing(self):
        """FIX.498: a props row the reading's life rows name, or whose quote opens a mob's room line, is the mob layer's (n/a)."""
        import room_record_checks as chk
        reading = {"features": [["life", "mobs_seen", [{"who": "a grey wolf", "role": "monster"}], "stated", "A grey wolf is here"]]}
        src = types.SimpleNamespace(mob_lines=[chk.mob_text("Some roots lie here, waiting to ensnare weary travellers.")])
        ctx = types.SimpleNamespace(src=src, life=chk.life_names(reading), prop_for=lambda q: None, features=[])
        self.assertEqual(chk.object_row(ctx, {"kind": "wolf", "what": "a grey wolf", "e": "A grey wolf is here"})[1]["state"], "n/a")
        self.assertEqual(chk.object_row(ctx, {"kind": "roots", "what": "roots", "e": "Some roots lie here waiting"})[1]["state"], "n/a")
        self.assertEqual(chk.object_row(ctx, {"kind": "barrel", "what": "a barrel", "e": "A barrel stands here"})[1]["state"], "missing")

    def test_a_living_thing_the_life_rows_state_is_never_missing(self):
        """MAPEDIT.679: an animal the reading states as plain text is the mob layer's, however its props row words it; a thing sharing
        the sentence is not."""
        import room_record_checks as chk
        reading = {"features": [["life", "animals", "brown fox", "stated", "brown fox is sleeping here"],
                                ["life", "animals", "rabbit", "stated", "a rabbit burrow gapes up blackly"],
                                ["life", "animals", "hens", "stated", "a few hens are slowly walking"],
                                ["life", "animals", "corpses of wild dogs", "stated", "corpses of wild dogs lie here"],
                                ["life", "mobs_seen", [{"who": "a bandit corpse"}], "stated", "The corpse of a bandit is lying here."],
                                ["life", "mobs_seen", [{"who": "mountain troll"}], "stated", "Mountain Troll is standing here"]]}
        ctx = types.SimpleNamespace(src=types.SimpleNamespace(mob_lines=[]), life=chk.life_names(reading), prop_for=lambda q: None, features=[])
        state = lambda kind, what, quote: chk.object_row(ctx, {"kind": kind, "what": what, "e": quote})[1]["state"]  # noqa: E731
        self.assertEqual(state("animal", "brown fox sleeping", "brown fox is sleeping here"), "n/a")
        self.assertEqual(state("troll", "three mountain trolls", "Mountain Troll is standing here"), "n/a")
        self.assertEqual(state("hay", "hens", "a few hens are slowly walking"), "n/a")
        self.assertEqual(state("corpse", "corpses of wild dogs", "corpses of wild dogs lie here"), "missing")
        self.assertEqual(state("corpse", "corpse of a bandit", "The corpse of a bandit is lying here."), "missing")
        self.assertEqual(state("hole", "rabbit burrows", "a rabbit burrow gapes up blackly"), "missing")

    def test_scree_under_a_canyon_wall_agrees_at_cliff(self):
        """The user (2026-11-13): a canyon-walled side the words call scree keeps its wall, the scree laid at its foot: C agrees there only."""
        import room_record_checks as chk
        row = {"side": "west", "kind": "scree", "where": "here"}
        for walls, state in (("w", "drawn"), ("", "disagree"), ("n", "disagree")):
            ctx = types.SimpleNamespace(letter=lambda side: "C", face=lambda side: "", walked=lambda side: False, heights={"canyon_walls": walls})
            self.assertEqual(chk.side_row(ctx, row)[1]["state"], state, walls)

    def test_a_room_without_readings_has_none(self):
        src = made_up()
        src.rr = {}
        self.assertEqual(rr.build_record(src, 1, "mm:1")["readings"], "none")

    def test_same_inputs_same_bytes(self):
        with tempfile.TemporaryDirectory() as one, tempfile.TemporaryDirectory() as two:
            for out in (one, two):
                rr.dump(os.path.join(out, "a.jsonl.gz"), [rr.build_record(made_up(), 1, "mume:1")])
            with open(os.path.join(one, "a.jsonl.gz"), "rb") as a, open(os.path.join(two, "a.jsonl.gz"), "rb") as b:
                self.assertEqual(a.read(), b.read())


class Notes(unittest.TestCase):
    """The room card lines: ranking, the three-item cut, DISAGREE first, parked view rows, empty lines left out."""

    def entry(self):
        return rn.room_entry(rr.build_record(made_up(), 1, "mume:1"))

    def test_made_up_room_lines(self):
        got = self.entry()
        self.assertTrue(any(i.startswith("lamp post") for i in got["d"]), got)
        self.assertIn("(black dragon: generic)", " ".join(got["d"]))
        self.assertTrue(got["m"][0].endswith("(DISAGREE)"), got)
        self.assertTrue(any("fence" in m for m in got["m"]), got)

    def test_no_item_is_dropped_and_a_long_one_is_cut_at_forty_chars(self):
        record = {"groups": {"objects": [
            {"what": "%s%s (north)" % (n * 4 + " an extremely long drawn thing of stone " * 3, n * 4), "source": "rr-6:props", "conf": 0.9,
             "drawn": {"state": "drawn", "by": "", "value": "x"}} for n in "mnopqrs"]}}
        got = rn.room_entry(record)
        self.assertEqual(len(got["d"]), 7)
        self.assertTrue(all(len(t) <= rn.TEXT_MAX for t in got["d"]), got)
        self.assertNotIn("m", got)

    def test_one_thing_is_never_both_drawn_and_missing(self):
        # FIX.490 (104164, 5001): the hedge drawn as the side and read again as an object is one thing, on Drawn only; a thing drawn
        # as the wrong thing (DISAGREE) stays on Missing, and a missing thing of other words stays
        def item(what, state):
            return {"what": what, "source": "rr-6:props", "conf": 0.9, "drawn": {"state": state, "by": "", "value": "x"}}
        record = {"groups": {"objects": [item("impenetrable briars of the hedge (north)", "drawn"),
                                         item("hedge of impenetrable briars (north)", "missing"),
                                         item("an old stone well (centre)", "missing")]}}
        got = rn.room_entry(record)
        self.assertEqual(len(got["d"]), 1, got)
        self.assertEqual(len(got["m"]), 1, got)
        self.assertIn("well", got["m"][0])
        record["groups"]["objects"][1]["drawn"]["state"] = "disagree"
        self.assertEqual(len(rn.room_entry(record)["m"]), 2)

    def test_a_shared_side_is_not_a_shared_thing_but_a_hedge_drawn_and_missing_is_one_line_and_an_unnamed_side_is_covered(self):
        def item(what, state, source="rr-6:props"):
            return {"what": what, "source": source, "conf": 0.9, "drawn": {"state": state, "by": "", "value": "x"}}

        def room(group, *pairs):
            return rn.room_entry({"groups": {group: [item(w, st) for w, st in pairs]}})
        got = room("objects", ("cliff (south)", "drawn"), ("ridge (south)", "missing"))
        self.assertEqual((got["d"], got["m"]), (["cliff south"], ["ridge south"]))
        got = room("objects", ("long hedge (north)", "drawn"), ("hedge (north)", "missing"))
        self.assertEqual(got, {"d": ["long hedge north"]})
        got = rn.room_entry({"groups": {"objects": [item("cliff (south)", "drawn")],
                                        "sides": [item("other south", "missing", "sd-2"), item("other east", "missing", "sd-2")]}})
        self.assertEqual(got["m"], ["other east"])
        got = room("objects", ("cliff (south)", "missing"), ("ridge (south)", "missing"))
        self.assertEqual(sorted(got["m"]), ["cliff south", "ridge south"])
        self.assertEqual(room("objects", ("hut (south)", "drawn"), ("hut (south)", "missing")), {"d": ["hut south"]})
        self.assertEqual(room("objects", ("inn (south)", "missing"), ("old inn (south)", "missing")).get("d", []), [])

    def test_a_stand_in_outside_the_kind_s_words_is_not_drawn(self):
        src = made_up()
        src.rr["mume:1"][1]["props"] = [
            {"kind": "workbench", "what": "two potter's wheels", "where": "centre", "e": "wheels"},
            {"kind": "pottery", "what": "kilns", "where": "west wall", "e": "kilns"},
            {"kind": "landing", "what": "rock jetty", "where": "harbour", "e": "jetty"},
            {"kind": "shelf", "what": "bookshelves", "where": "wall", "e": "shelves"}]
        src.props["mume:1"]["baked_props"] = [
            {"prop": "workbench", "evidence": 'reading: workbench "wheels" [rr-7]'}, {"prop": "pottery@west", "evidence": 'reading: pottery "kilns" [rr-7]'},
            {"prop": "landing", "evidence": 'reading: jetty "jetty" [rr-7]'}, {"prop": "shelf", "evidence": 'reading: shelf "shelves" [rr-7]'}]
        record = rr.build_record(src, 1, "mume:1")
        got = states(record)
        self.assertEqual(got["two potter's wheels (centre)"], "generic")
        self.assertEqual(got["kilns (west wall)"], "generic")
        self.assertEqual(got["rock jetty (harbour)"], "generic")   # jetty -> landing (the alias), but a landing is planks, not rock
        self.assertEqual(got["bookshelves (wall)"], "drawn")       # a compound ending in a covered word
        text = " ".join(rn.room_entry(record)["d"])
        self.assertIn("kilns west as pottery", text)
        self.assertIn("as landing (wood)", text)

    def test_a_material_the_kind_is_made_of_stays_drawn(self):
        src = made_up()
        src.rr["mume:1"][1]["props"] = [{"kind": "landing", "what": "wooden jetty", "where": "harbour", "e": "jetty"},
                                        {"kind": "statue", "what": "marble statue", "where": "centre", "e": "statue"}]
        src.props["mume:1"]["baked_props"] = [{"prop": "landing", "evidence": 'reading: jetty "jetty" [rr-7]'},
                                              {"prop": "statue", "evidence": 'reading: statue "statue" [rr-7]'}]
        got = states(rr.build_record(src, 1, "mume:1"))
        self.assertEqual(got["wooden jetty (harbour)"], "drawn")
        self.assertEqual(got["marble statue (centre)"], "drawn")   # no material declared for the kind: not judged

    def test_a_parked_thing_row_reaches_the_read_not_drawn_line(self):
        record = {"groups": {"story": [{"what": "services.sells: pottery, clay and wooden toys", "source": "rr-6:services.sells", "conf": 0.9,
                                        "drawn": {"state": "parked", "by": "", "value": None}}],
                             "objects": [{"what": "life.mobs_seen: a dwarven potter", "source": "rr-6:life.mobs_seen", "conf": 0.9,
                                          "drawn": {"state": "parked", "by": "", "value": None}}]}}
        self.assertEqual(rn.room_entry(record), {"r": ["pottery, clay and wooden toys"]})

    def test_a_size_the_reading_names_is_carried_to_the_card(self):
        for size in ("gigantic", "tiny"):
            item = rr.make_item("vegetation.trees: laurel, yew", "rr-6:vegetation.trees", "stated", "Two %s trees grow near" % size,
                                {"state": "generic", "by": "", "value": "tree"})
            self.assertEqual(item["size"], [size])
            got = rn.room_entry({"groups": {"growth": [item]}})
            self.assertIn("%s: generic" % size, got["d"][0])

    def test_a_bridge_drawn_by_the_hand_layer_or_the_catalogue_is_not_missing(self):
        src = made_up()
        src.rr["mume:1"][1]["props"] = [{"kind": "bridge", "what": "low stone bridge", "where": "over the river", "e": "a bridge"}]
        src.props["mume:1"]["baked_props"] = []
        self.assertEqual(states(rr.build_record(src, 1, "mume:1"))["low stone bridge (over the river)"], "missing")
        src.layers = {"readings": {"mume:1": {"add": ["bridge:stone@east"]}}}
        self.assertEqual(states(rr.build_record(src, 1, "mume:1"))["low stone bridge (over the river)"], "drawn")
        src.layers = {}
        src.bridges = {"mume:1": {"today": "bridge@north"}}
        self.assertEqual(states(rr.build_record(src, 1, "mume:1"))["low stone bridge (over the river)"], "drawn")

    def test_water_drawn_under_a_bridge_deck_is_not_missing(self):
        src = made_up()
        src.rr["mume:1"][1]["features"] = [["water", "kind", "river", "stated", "rushing river below"]]
        self.assertEqual(states(rr.build_record(src, 1, "mume:1"))["water.kind: river"], "missing")
        src.bridge_water = {"1": {"kind": "bridge", "river": "9"}}
        self.assertEqual(states(rr.build_record(src, 1, "mume:1"))["water.kind: river"], "drawn")

    def test_parked_view_row_counts_only_when_it_names_a_built_thing(self):
        def view(text_):
            return {"groups": {"story": [{"what": "view.north: " + text_, "source": "rr-6:view.north", "conf": 0.9,
                                          "drawn": {"state": "parked", "by": "", "value": None}}]}}
        self.assertEqual(len(rn.room_entry(view("a gate into a filthy camp")).get("m", [])), 1)
        self.assertEqual(rn.room_entry(view("the road to the Shire")), {})

    def test_plain_room_has_no_lines(self):
        self.assertEqual(rn.room_entry({"groups": {}}), {})

    def test_same_records_same_bytes(self):
        with tempfile.TemporaryDirectory() as one, tempfile.TemporaryDirectory() as two:
            rr.dump(os.path.join(one, "a.jsonl.gz"), [rr.build_record(made_up(), 1, "mume:1")])
            outs = []
            for n in (1, 2):
                path = os.path.join(one, "n%d.json.gz" % n)
                rn.make(one, path)
                with open(path, "rb") as handle:
                    outs.append(handle.read())
            self.assertEqual(outs[0], outs[1])


class ReadRoom(unittest.TestCase):
    """One made-up room holding each kind of row the readings and the bake have for a place outdoors: its states, and its card."""

    @classmethod
    def setUpClass(cls):
        cls.src = src = made_up()
        reading = src.rr["mume:1"][1]
        reading["verdicts"] = {"landform": ["valley_floor", "stated", "a valley"]}
        reading["rises"] = [["north", "+"]]
        reading["exits"] = {"west": {"door": [{"look": "long roots"}, "stated", "hidden among long roots"]}}
        reading["props"] = [{"kind": "sign", "what": "big sign with a golden eye", "where": "centre", "e": "a big sign"},
                            {"kind": "ridge", "what": "a ridge", "where": "centre", "e": "a ridge"}]
        reading["features"] = [
            ["view", "north", "smoke of a camp", "stated", "smoke"], ["ambience", "fog", "smoke", "stated", "smoke"],
            ["ambience", "particles", "ash", "stated", "ash"], ["ground", "cover", "leaves", "stated", "leaves"],
            ["place", "enclosure", "walled", "stated", "a yard"], ["water", "named", "Hoarwell", "stated", "the Hoarwell"],
            ["vegetation", "trees", "beech", "stated", "beeches"], ["vegetation", "undergrowth", "thorny bushes", "stated", "bushes"],
            ["built", "structures", "gatehouse", "stated", "a gatehouse"]]
        src.sd["mume:1"] = {"sides": [
            {"side": "south", "kind": "sheer_cliff", "where": "here", "basis": "stated", "quote": "cliffs", "height": "several hundred feet high"}],
            "features": [{"kind": "boulders", "side": "north", "basis": "stated", "quote": "boulders"}]}
        src.props["mume:1"]["baked_props"] = [
            {"prop": "sign", "evidence": 'reading: sign "a big sign" [rr-7]'}, {"prop": "tree", "evidence": "row:vegetation.trees"},
            {"prop": "bush", "evidence": "row:vegetation.undergrowth"}, {"prop": "ruins", "evidence": "row:built.structures [rr-7: ruins]"}]
        src.heights["1"] = {"sides": "FFCF", "floor": 1.0, "faces": "sR1", "side_facts": {"s": ["C", 7.0]}}
        src.features_by_id = {"1": [{"kind": "boulder_field", "side": "north"}]}
        src.doors = {"1:west": {"leaf": "roots", "look": "roots"}}
        src.layers = {"ground": {"mume:1": {"ground_cover": {"family": "leaves"}, "particles": {"family": "ash"}}}}
        src.fronts = {"mume:1": [("s1", {"kind": "cave", "name": "a den", "icon": "cave"}, "west"),
                                 ("s2", {"kind": "tower", "name": "a guard tower", "icon": "tower"}, "east")]}
        cls.record = rr.build_record(src, 1, "mume:1")
        cls.entry = rn.room_entry(cls.record)

    def test_each_row_has_the_state_of_what_the_bake_drew(self):
        self.assertEqual(states(self.record), {
            "sheer_cliff south": "drawn", "height several hundred feet high south": "disagree", "boulders north": "drawn",
            "big sign with a golden eye (centre)": "generic", "a ridge (centre)": "missing", "view.north: smoke of a camp": "parked",
            "ambience.fog: smoke": "missing", "ambience.particles: ash": "drawn", "ground.cover: leaves": "drawn",
            "place.enclosure: walled": "missing", "water.named: Hoarwell": "missing", "vegetation.trees: beech": "generic",
            "vegetation.undergrowth: thorny bushes": "generic", "built.structures: gatehouse": "generic",
            "landform valley_floor": "missing", "exit west door: long roots": "drawn", "mouth west: a den": "drawn",
            "mouth east: a guard tower": "drawn"})

    def test_the_card_says_what_is_drawn_and_what_is_not(self):
        drawn, missing = " | ".join(self.entry["d"]), " | ".join(self.entry["m"])
        for words in ("cave mouth west", "tower entrance east", "roots", "cliff south", "ash fall", "leaves ground", "golden eye: generic",
                      "gatehouse", "beech"):
            self.assertIn(words, drawn)
        for words in ("ridge", "Hoarwell", "walled enclosure (no sides)", "valley floor", "smoke", "camp", "several hundred", "(DISAGREE)"):
            self.assertIn(words, missing)
        self.assertNotIn("tower", missing)


class Census(unittest.TestCase):
    def test_it_counts_the_disagree_rows_by_category_and_key(self):
        src = made_up()
        tall = made_up()
        tall.sd["mume:1"]["sides"][0]["height"] = "300 feet"
        tall.heights["1"]["side_facts"] = {"w": ["S", 7.0]}
        with tempfile.TemporaryDirectory() as out:
            rr.dump(os.path.join(out, "a.jsonl.gz"), [rr.build_record(src, 1, "mume:1"), rr.build_record(tall, 1, "mume:1")])
            rr.dump(os.path.join(out, "b.jsonl.gz"), [rr.build_record(src, 1, "mume:1")])
            self.assertEqual(rr.census(out), {"sides": {"sheer_cliff\u2192S": 3}, "height": {"quoted\u2192drawn over 2x": 1}})


class RealFiles(unittest.TestCase):
    """The shipped files as the tool joins them: every source answers for some room, and a record and its card come out of each."""

    def test_every_source_is_joined(self):
        try:
            rr.world_file("heights.json")
        except SystemExit:
            self.skipTest("baked outputs not available")
        src = rr.Sources()
        seen = set()
        for rid in sorted(src.mm)[::20]:
            record = rr.build_record(src, rid, src.keys[rid])
            rn.room_entry(record)
            seen |= {(item["drawn"].get("by") or "").split(":")[0] for items in record["groups"].values() for item in items
                     if item["drawn"]["state"] in ("drawn", "generic", "disagree")}
        self.assertLessEqual({"heights.json", "height_fine.bin", "edges.json.gz", "features.json.gz", "found.json", "props.json.gz",
                              "readings_ground.json", "readings_materials.json", "readings_sides.json", "readings_water.json"}, seen)


class ShippedNotes(unittest.TestCase):
    path = os.path.join(ROOT, "data", "world", "room_notes.json.gz")

    def test_size_budget_and_shape(self):
        if not os.path.exists(self.path):
            self.skipTest("run tools/room_record.py notes")
        self.assertLessEqual(os.path.getsize(self.path), rn.BUDGET_BYTES)
        import json
        with gzip.open(self.path, "rt", encoding="utf-8") as handle:
            data = json.load(handle)
        self.assertEqual(data["schema"], rn.SCHEMA)
        for key, entry in data["rooms"].items():
            self.assertTrue(entry and set(entry) <= {"d", "m", "r"} and all(entry.values()), key)
            for items in entry.values():
                for item in items:
                    body = item.rsplit(" (", 1)[0] if item.endswith((": generic)", "(generic)", "(DISAGREE)")) else item
                    self.assertLessEqual(len(body), rn.READ_MAX + 24, item)



class CardBuilders(unittest.TestCase):
    def test_a_named_builder_of_a_walled_room_reaches_the_card(self):
        import room_notes
        item = {'what': 'provenance.built_by: numenorean the hall', 'drawn': {'state': 'missing'}}
        self.assertEqual(room_notes.builder(item, 'INDOORS'), (45, 'Númenórean walls (plain kit)', 'builder'))
        self.assertEqual(room_notes.builder(dict(item, drawn={'state': 'drawn'}), 'CAVERN')[1], 'Númenórean walls')
        self.assertIsNone(room_notes.builder(item, 'ROAD'))                  # a road has no wall kit
        self.assertIsNone(room_notes.builder(dict(item, what='provenance.built_by: natural'), 'CAVERN'))

    def test_the_card_follows_the_kit_the_bake_laid(self):
        import room_record_checks as chk

        class Ctx:
            id = '7'
            edge_rows = [{'dir': 'north', 'edge': {'a': '7', 'b': '8', 'kit_a': {'kit': 'dwarven_ruined'}, 'kit_b': {'kit': ''}}},
                         {'dir': 'east', 'edge': {'a': '9', 'b': '7', 'kit_a': {'kit': 'mannish'}, 'kit_b': {'kit': ''}}}]
        self.assertEqual(chk.kit_laid(Ctx, 'dwarven'), 'dwarven_ruined')     # a ruin: the kit's state variant counts as the people's
        self.assertEqual(chk.kit_laid(Ctx, 'mannish_bree'), '')              # the other face's kit is the other room's
        self.assertEqual(chk.kit_laid(Ctx, 'hobbit'), '')
        Ctx.edge_rows = [{'dir': 'north', 'edge': {'a': '7', 'b': '8', 'kit_a': {'kit': 'rivendell_panel'}, 'kit_b': {'kit': ''}}}]
        self.assertEqual(chk.kit_laid(Ctx, 'elven'), 'rivendell_panel')
        Ctx.edge_rows = [{'dir': 'north', 'edge': {'a': '7', 'b': '8'}}]
        self.assertIsNone(chk.kit_laid(Ctx, 'dwarven'))                      # no kit facts: the caller falls back

if __name__ == "__main__":
    unittest.main()

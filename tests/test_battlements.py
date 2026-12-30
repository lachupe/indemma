"""Battlements (FEAT.322; bake/side_pieces/battlements.py, side_kits.parapet()/run()): a wall walk's or a tower top's closed sides, on synthetic frames. Rules any
correct map satisfies: a battlement room's sides are never room high, its outer side is a merlon run that covers the side, its inner side over the
yard a knee-high kerb, a face the edge bake left without facts is closed all the same, and a room the rule does not name is left as it was.

    python3 -m unittest tests.test_battlements
"""
import unittest
from pathlib import Path

import numpy as np

from bake.room_rules import wall_kits  # noqa: E402
from bake.side_pieces import battlements as bl
from bake.coarse_plan import plan_world as pw
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_fallen
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_open
from bake.side_pieces import side_pieces as sp
from tests.test_side_kits import closed, covered, ground_of, stone


def row(x, y, storey, sky):
    """A frame row (side_frames.ROW): west, south, width, height, storey, floor, scale, walls, sky, terrain."""
    return [x - 0.5, y - 0.5, 1.0, 1.0, storey, 0.0, 1.0, "kkkk", sky, "ROAD", "", ""]


def fort(name="Southern Battlements", storey=2, sky="open", yard="Old Courtyard", facts=True):
    """A walk w over a yard y north of it and a hall h south of it (both on storey 0); w's north and south sides closed, nobody across."""
    rows = {"w": row(0, 0, storey, sky), "y": row(0, 1, 0, "open"), "h": row(0, -1, 0, "roofed")}
    facts_of = {"y": yard, "h": "The Great Hall", "w": name}
    rooms = {"w": {"x": 0, "y": 0, "z": 0, "terrain": "ROAD", "region": "r", "floor": 10.0, "text": "", "name": name}}
    walk = stone(kit="mannish_ruined", roofed=sky != "open") if facts else None
    edges = [closed(r, s, **({"kit_a": walk} if walk else {})) for r, s in (("w", "north"), ("w", "south"))]
    world = dict(pw.make_world(rooms), plates={}, frame_rows=rows, frame_facts={k: {"name": v} for k, v in facts_of.items()})
    return world, edges


def laid(world, edges):
    composed = sc.compose(world, edges)
    doc = {"sides": composed["sides"], "runs": composed["runs"]}
    flat = ground_of(lambda X, Y: np.full(X.shape, 10.0))
    return sp.verify(sp.run(world, edges, doc, flat), world, edges, doc, flat)


class Rule(unittest.TestCase):
    def test_the_side_over_the_yard_is_a_kerb_every_other_a_run(self):
        world, edges = fort()
        self.assertEqual([bl.side_of(world, e, "a") for e in edges], [bl.KERB, bl.RUN])

    def test_a_tower_whose_words_say_you_lean_on_the_battlement_is_one(self):
        world, edges = fort(name="Gate Tower")
        world["rooms"]["w"]["text"] = "You proceed with caution as you lean\non the battlement."
        self.assertEqual([bl.side_of(world, e, "a") for e in edges], [bl.RUN, bl.RUN])
        world["rooms"]["w"]["text"] = "The battlements rise above you."
        self.assertEqual([bl.side_of(world, e, "a") for e in edges], [None, None])

    def test_a_room_the_rule_does_not_name_is_read_as_it_is(self):
        for world, edges in (fort(name="Old Road"), fort(storey=0), fort(sky="roofed")):
            for e in edges:
                self.assertIs(bl.with_facts(world, e), e)

    def test_a_side_the_hand_states_as_a_parapet_is_a_run_and_its_other_sides_are_not(self):
        world, edges = fort(name="The Gatehouse's Roof")
        self.assertEqual([bl.side_of(world, e, "a") for e in edges], [None, None])
        world["hand_parapets"] = frozenset({("w", "north")})
        self.assertEqual([bl.side_of(world, e, "a") for e in edges], [bl.RUN, None])
        self.assertLessEqual(bl.with_facts(world, edges[0])["kit_a"]["low"], bl.MOST)

    def test_the_hand_layer_states_its_high_parapets_and_no_low_wall(self):
        import json
        import os
        import tempfile
        from unittest import mock

        from bake.side_plan import side_hand

        rows = {"k:1": {"side_kinds": {"north": {"kind": "parapet"}, "south": {"kind": "parapet", "height": "low"}, "east": {"kind": "open"}}},
                "k:2": {"side_kinds": {"west": {"kind": "parapet", "height": "low"}}},
                "k:3": {"wall_kit": "havens_wall"},
                "k:gone": {"side_kinds": {"north": {"kind": "parapet"}}}}
        with tempfile.TemporaryDirectory() as tmp, mock.patch("bake.inputs.room_reading.load", return_value=None), \
             mock.patch("bake.inputs.room_reading.by_key", return_value=({}, {"k:1": 1, "k:2": 2, "k:3": 3})):
            self.assertEqual(side_hand.hand_parapets("map", tmp), frozenset())
            with open(os.path.join(tmp, "layout_hand.json"), "w") as out:
                json.dump({"rooms": rows}, out)
            self.assertEqual(side_hand.hand_parapets("map", tmp), frozenset({("1", "north")}))

    def test_a_stated_parapet_on_the_ground_or_under_a_roof_is_read_as_it_is(self):
        for world, edges in (fort(name="Old Road", storey=0), fort(name="Old Road", sky="roofed")):
            world["hand_parapets"] = frozenset({("w", "north"), ("w", "south")})
            for e in edges:
                self.assertIs(bl.with_facts(world, e), e)

    def test_a_lower_room_not_named_as_the_places_inside_is_outside(self):
        world, edges = fort(yard="Before the Gates")
        self.assertEqual([bl.side_of(world, e, "a") for e in edges], [bl.RUN, bl.RUN])


    def test_a_kit_that_stands_in_for_a_people_in_a_place_has_the_peoples_run_and_ruin(self):
        placed = [(people, kit) for row in wall_kits.part("places").values() for people, kit in wall_kits.stands_for(row).items() if kit not in bl.PIECES]
        self.assertTrue(placed)
        for people, kit in placed:
            for ruined in (False, True):
                self.assertEqual(bl.piece_of(kit, ruined), bl.piece_of(people, ruined), (kit, ruined))
            edges = [{"key": "k", "kit_a": {"kit": held}} for held in (kit, people)]
            self.assertEqual(*[side_fallen.ruin_makes([e]) for e in edges])


    def test_a_walk_without_facts_takes_the_kit_of_its_place(self):
        world, edges = fort(facts=False)
        self.assertEqual({bl.with_facts(world, e)["kit_a"]["face_kit"] for e in edges}, {"fornost_blind"})
        frames = {place: {"rooms": {"w": []}} for place, row in wall_kits.part("places").items() if isinstance(row, str) and wall_kits.stands_for(row)}
        self.assertTrue(frames)
        for place, frame in frames.items():
            world["placed"] = bl.placed_kits({place: frame})
            for e in edges:
                kit = bl.with_facts(world, e)["kit_a"]["face_kit"]
                self.assertIn(kit, wall_kits.stands_for(wall_kits.place_row([place])).values())
                self.assertIn("old_stone", bl.piece_of(kit, False)[0])

    def test_a_place_with_its_own_table_gives_its_open_rooms_nothing(self):
        frames = {place: {"rooms": {"w": []}} for place, row in wall_kits.part("places").items() if not isinstance(row, str)}
        self.assertTrue(frames)
        self.assertEqual(bl.placed_kits(frames), {})

    def test_the_room_facts_mark_earth_fort_walks_and_watch_towers(self):
        import os
        import tempfile
        from types import SimpleNamespace
        from unittest import mock

        fake_rooms = [
            SimpleNamespace(id="1", x=0, y=0, z=0, terrain="INDOORS", name="Northern Battlements", area="Rohan",
                            desc="A walkway supported with wooden spikes forming the parapets.", loadflags=()),
            SimpleNamespace(id="2", x=0, y=-1, z=0, terrain="INDOORS", name="Southern Battlements", area="Rohan",
                            desc="The battlements stand as high as four feet along all the walls.", loadflags=()),
            SimpleNamespace(id="3", x=0, y=0, z=0, terrain="INDOORS", name="North Tower", area="Rohan",
                            desc="Above the battlements, leather strips are tied about the posts.", loadflags=()),
            SimpleNamespace(id="4", x=1, y=0, z=0, terrain="INDOORS", name="Walled Watchtower", area="Rohan",
                            desc="Above the battlements, its walls are made of thick planks.", loadflags=()),
        ]
        with tempfile.TemporaryDirectory() as tmp:
            ov = os.path.join(tmp, "ov")
            os.makedirs(ov)
            with open(os.path.join(ov, "regions.json"), "w") as out:
                out.write('{"areas":{},"regions":{}}')
            facts = {
                "1": {"wall_look": "earth", "watch_platform": False},
                "2": {"wall_look": "earth", "watch_platform": False},
                "3": {"wall_look": "earth", "watch_platform": True},
                "4": {"wall_look": "timber", "watch_platform": True},
            }
            with mock.patch("bake.shared.mapxml.rooms_of", return_value=fake_rooms), \
                 mock.patch("bake.inputs.sky.skies_for_map", return_value=SimpleNamespace(of=lambda rid: "open")), \
                 mock.patch("bake.surface.desolation.record", return_value=({}, [])):
                loaded = pw.load_world(tmp, {"1": 4.6, "2": 4.6, "3": 9.2, "4": 9.2}, ov, None, set(), set())
        side_open.mark_rooms(loaded["rooms"], {rid: sp.room_mark(fact) for rid, fact in facts.items()})
        loaded["frame_rows"] = {
            "1": [0.0, 0.0, 1.0, 1.0, 0, 4.6, 1.0, "----", "open", "INDOORS", "", ""],
            "2": [0.0, -1.0, 1.0, 1.0, 0, 4.6, 1.0, "----", "open", "INDOORS", "", ""],
            "3": [0.0, 0.0, 1.0, 1.0, 0, 9.2, 1.0, "kkkk", "open", "INDOORS", "", ""],
            "4": [1.0, 0.0, 1.0, 1.0, 0, 9.2, 1.0, "kkkk", "open", "INDOORS", "", ""],
        }
        e1 = bl.with_facts(loaded, closed("1", "north"))["kit_a"]
        self.assertEqual(e1["face_kit"], "earth_stakes")
        self.assertIn("Breastwork_Timber_Stakes", bl.piece_of(e1["face_kit"], False)[0])
        e2 = bl.with_facts(loaded, closed("2", "south"))["kit_a"]
        self.assertEqual(e2["face_kit"], "earth")
        self.assertIn("bank-crest", bl.piece_of(e2["face_kit"], False)[0])
        e3 = bl.with_facts(loaded, closed("3", "north", kit_a=dict(stone(), look="earth", roofed=True)))["kit_a"]
        self.assertEqual(e3["crest"], bl.WATCH_RAIL)
        self.assertEqual(bl.WATCH_RAIL, "woodsman_rail")
        self.assertAlmostEqual(e3["low"], bl.WATCH_LOW)
        self.assertFalse(e3["roofed"])
        walled_edge = closed("4", "north", kit_a=dict(stone(), look="timber", roofed=True))
        e4 = bl.with_facts(loaded, walled_edge)["kit_a"]
        self.assertNotIn("crest", e4)
        self.assertTrue(e4["roofed"])

    def test_spikes_rise_over_the_walk_as_high_as_the_words_say(self):
        said = "The platform is supported with wooden spikes\nthat continue another ten feet into the air, forming the parapets."
        for text, high, top in ((said, 3.0, 3.0), ("Wooden spikes form the parapets.", 0.0, bl.PIECES["earth_stakes"][1] - sk.PARAPET_SINK)):
            world, edges = fort()
            world["rooms"]["w"].update(text=text, wall_look="earth")
            self.assertEqual(bl.stake_height(text)[0], high, text)
            south = [p for p in laid(world, edges[1:])["pieces"].get("w:south|") if p.role == sk.KIT]
            self.assertTrue(south, text)
            for p in south:
                self.assertAlmostEqual(p.z + p.h - 10.0, top, 2, (text, p.mesh))
                self.assertLessEqual(p.h / sk.bounds(p.mesh[4:])[1], sk.STRETCH_MOST, (text, p.mesh))

    def test_earth_fort_front_with_stone_cause_is_not_demoted_to_field_wall(self):
        world, _ = fort(name="Fort Road", storey=0, sky="open")
        world["rooms"]["y"] = {"name": "Courtyard", "text": "", "terrain": "INDOORS", "floor": 0.0}
        e = {"key": "w:north|y:south", "kind": "drawn", "a": "w", "b": "y", "dir_a": "north", "dir_b": "south",
             "kit_a": {"built": False, "cause": "stone", "family": "natural", "kit": "", "face_kit": "", "look": "earth", "roofed": True},
             "kit_b": {"built": False, "cause": "stone", "family": "natural", "kit": "", "face_kit": "", "look": "earth", "roofed": False}}
        self.assertNotEqual(sk.decide(world, e), "field")

    def test_watch_platform_accepts_open_timber_lookout_above_battlements(self):
        from types import SimpleNamespace

        from bake.room_rules.room_facts import presentation
        from bake.room_rules.room_facts import sky as sky_mod

        class FakeCat:
            def name(self, rid):
                return self.field(rid, "name")
            def field(self, rid, name, default=""):
                if name == "terrain":
                    return "INDOORS"
                if name == "name":
                    return {"1": "North Tower", "2": "Closed Tower", "3": "Ruined Watchtower"}[rid]
                if name == "description":
                    if rid == "1":
                        return "More than ten feet above the battlements, this watchtower has leather strips tied about the posts."
                    if rid == "3":
                        return "The level above this watchtower has crumbled away, and the planks are splintered."
                    return "Stone battlements surround this watchtower with timber beams."
                return default
            def deathtrap(self, rid):
                return False
            def undrawn(self, rid):
                return False
        w = SimpleNamespace(catalogue=FakeCat(), sky=SimpleNamespace(look_sky=lambda rid: sky_mod.OPEN))
        self.assertTrue(presentation.watch_platform(w, "1"))
        self.assertFalse(presentation.watch_platform(w, "2"))
        self.assertFalse(presentation.watch_platform(w, "3"))


class Laid(unittest.TestCase):
    def check(self, world, edges):
        result = laid(world, edges)
        north, south = result["pieces"].get("w:north|") or [], result["pieces"].get("w:south|") or []
        self.assertTrue(north and south, "a battlement side left open")
        for p in north + south:
            self.assertLessEqual(p.h, bl.MOST + sk.PARAPET_SINK, p.mesh)          # never room high
        self.assertTrue(all(p.h <= bl.KERB_LOW + sk.PARAPET_SINK + 1e-6 for p in north))       # the kerb over the yard
        self.assertTrue(all(p.role == sk.KIT and p.mesh.startswith("kit:") for p in south))      # the merlon run outside
        self.assertLess(covered(south, CELL), 0.05)                                    # corner to corner
        for rule in ("T0", "T1", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)

    def test_a_walk_with_kit_facts_gets_its_run_and_kerb(self):
        self.check(*fort())

    def test_a_walk_the_edge_bake_left_without_facts_is_closed_too(self):
        self.check(*fort(name="Crumbling Battlement", facts=False))

    def test_a_kept_walk_stands_the_house_kits_battlement_low_enough_to_look_over(self):
        for kit in ("numenorean", "mannish"):
            world, edges = fort()
            edges = [dict(e, kit_a=stone(kit=kit, roofed=False)) for e in edges]
            south = [p for p in laid(world, edges)["pieces"].get("w:south|") or [] if p.role == sk.KIT]
            self.assertTrue(south, kit)
            for p in south:
                self.assertIn("house_parts/old_stone/battlement", p.mesh, kit)
                self.assertNotIn("ruined", p.mesh, kit)
                self.assertLess(p.z + p.h - 10.0, 1.5, kit)

    def test_a_tower_whose_words_call_it_crumbling_takes_the_worn_battlement(self):
        lean = "You lean on the battlement. "
        for text, worn in (("You stand on top of this old,\ncrumbling tower.", True), ("Ruined parts of the city lie below this tower.", False)):
            world, edges = fort(name="Gate Tower", facts=False)
            world["rooms"]["w"]["text"] = lean + text
            south = [p for p in laid(world, edges[1:])["pieces"].get("w:south|") or [] if p.role == sk.KIT]
            self.assertTrue(south, text)
            for p in south:
                self.assertIn("house_parts/old_stone/battlement", p.mesh, text)
                self.assertEqual(p.mesh.endswith("-ruined"), worn, (text, p.mesh))

    def test_an_elven_builders_walk_without_facts_wears_no_stone_of_men(self):
        for culture, worn, name, piece in (("elven", "rivendell_house", "Southern Battlements", "elven"), ("silvan", "", "Southern Battlements", "elven"),
                                           ("elven", "elven_ruined", "Rampart's End", "old_stone_ruined"), ("elven", "", "Broken Rampart", "old_stone_ruined"),
                                           ("numenorean", "numenorean", "Southern Battlements", "kept")):
            world, edges = fort(name=name, facts=False)
            side_open.mark_rooms(world["rooms"], {"w": sp.room_mark({"culture": culture, "kit": worn})})
            facts = bl.with_facts(world, edges[1])["kit_a"]
            self.assertEqual(bl.piece_of(facts["face_kit"], False), bl.PIECES[piece], (culture, worn, name))

    def test_a_roof_whose_words_name_crenels_takes_its_elven_builders_run(self):
        for culture, piece in (("silvan", "elven"), ("mannish", "kept")):
            world, edges = fort(name="The Great Green Wall", facts=False)
            world["rooms"]["w"].update(built=True, culture=culture, text="Large crenellations blend in with the wall.")
            out, named = bl.roof_edge(world, edges[1])
            self.assertTrue(named)
            self.assertEqual((out["kit_a"]["battlement"], bl.piece_of(out["kit_a"]["face_kit"], False)), (bl.RUN, bl.PIECES[piece]), culture)

    def test_a_stone_towers_open_top_is_its_wall_whatever_its_floor_is(self):
        for name, text, stood, crest, kit in (("Ruined Watchtower", "The planks are splintered.", None, None, "mannish_ruined"),
                                              ("Roof Of A Ruined Tower", "", None, None, "numenorean_ruined"),
                                              ("Top Of The Tower", "A flat roof.", None, None, "numenorean"),
                                              ("Wooden Watchtower", "The planks creak.", None, "wood_rail", "numenorean"),
                                              ("Tower In The Boughs", "The planks creak.", "tree", "wood_rail", "numenorean"),
                                              ("A Lookout", "The planks creak.", None, "wood_rail", "numenorean")):
            room = {"name": name, "text": text, "stands_on": stood, "culture": "mannish" if "Watch" in name else "numenorean"}
            facts = bl.edge_facts(dict(bl.PLAIN_FACTS, kit=room["culture"], face_kit=room["culture"]) if kit.startswith("mannish")
                                  else bl.PLAIN_FACTS, None, "", room)
            self.assertEqual((facts.get("crest"), facts["face_kit"]), (crest, kit), name)
            if not crest and bl.stone_tower(room):
                self.assertEqual(facts["low"], bl.PARAPET_LOW, name)

    def test_no_land_course_stands_on_a_stone_towers_top(self):
        for name, tower in (("Roof Of A Ruined Tower", True), ("Northern Wall", False)):
            world, edges = fort(name=name, facts=False)
            world["rooms"]["w"].update(built=True, culture="numenorean", terrain="FIELD")
            south = sc.compose(world, edges[1:])["sides"]["w:south|"]
            self.assertEqual(south["blocker"] == "kit_wall", tower, (name, south["blocker"]))

    def test_every_run_model_is_installed(self):
        import os
        for file, high, depth in bl.PIECES.values():
            self.assertTrue(os.path.exists(os.path.join(sk.HERE, "assets", wall_kits.kit_file(file) + ".glb")), file)
            self.assertLessEqual(high, bl.MOST)
            self.assertIn(wall_kits.kit_file(file), sk.PROPS)

    def test_no_crest_or_battlement_row_names_the_old_wall_kit(self):
        for file, _, _ in [*bl.PIECES.values(), *sk.CRESTS.values()]:
            self.assertFalse(wall_kits.kit_file(file).startswith("wallkits/"), file)

    def test_the_game_and_the_bake_name_no_low_wall_of_the_old_wall_kit(self):
        root = Path(sk.HERE)
        named = [str(path.relative_to(root)) for folder, ending in (("src", "gd"), ("bake", "py")) for path in (root / folder).rglob("*." + ending)
                 if "low_walls/" in path.read_text(encoding="utf-8")]
        self.assertEqual([], named)


class EarthCrest(unittest.TestCase):
    """FIX.212: an earth wall top's closed sides (KitFace `crest` earth, CREST_LOW) are its turf crest run, never a course of the family's stone."""

    def test_an_earth_wall_tops_sides_are_its_turf_crest(self):
        from bake.edges import kit_face
        world, edges = fort(name="Northern Wall", storey=1)
        walk = dict(stone(kit="elven"), low=kit_face.CREST_LOW, crest=kit_face.EARTH_CREST)
        edges = [dict(e, kit_a=walk) for e in edges]
        result = laid(world, edges)
        crest = "kit:" + wall_kits.kit_file(sk.CRESTS[kit_face.EARTH_CREST][0])
        for key in ("w:north|", "w:south|"):
            ps = result["pieces"].get(key) or []
            self.assertTrue(ps, key)
            self.assertTrue(all(p.mesh == crest and p.h <= kit_face.CREST_LOW + 1e-6 for p in ps), key)
            self.assertLess(covered(ps, CELL), 0.05, key)
        for rule in ("T0", "T1", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)

    def test_a_rail_crest_is_its_kits_balustrade_from_corner_to_corner(self):
        from bake.edges import kit_face
        rails = [str(row["rail"]) for row in wall_kits.kits().values() if row.get("rail")]
        self.assertTrue(rails)
        for rail in rails:
            world, edges = fort(name="Balcony", storey=1)
            edges = [dict(e, kit_a=dict(stone(kit="elven"), low=kit_face.RAIL_LOW, crest=rail)) for e in edges]
            result = laid(world, edges)
            for key in ("w:north|", "w:south|"):
                ps = result["pieces"].get(key) or []
                self.assertEqual({p.mesh for p in ps}, {"kit:" + wall_kits.kit_file(sk.CRESTS[rail][0])}, key)
                self.assertTrue(all(p.h <= kit_face.RAIL_LOW + 1e-6 for p in ps), key)
                self.assertLess(covered(ps, CELL), 0.05, key)
            for rule in ("T0", "T1", "T9"):
                self.assertEqual(result["failures"][rule], [], (rail, rule))

    def test_two_crest_runs_that_meet_at_a_corner_close_it_without_crossing(self):
        world, _ = fort(name="Balcony", storey=1)
        walk = dict(stone(kit="elven"), low=1.0, crest=sk.ELVEN_LOW)
        sides = {side: "w:%s|" % side for side in ("north", "east", "south", "west")}
        result = laid(world, [closed("w", side, kit_a=walk) for side in sides])
        for side, key in sides.items():
            g, ps = result["geos"][key], result["pieces"][key]
            deep = abs(sk.box(ps[0].mesh[4:])[1][2] - sk.box(ps[0].mesh[4:])[0][2]) * ps[0].deep
            past = deep / 2.0 if side in ("north", "south") else -deep / 2.0
            self.assertAlmostEqual(min(p.u - p.wr for p in ps), -past, delta=0.02, msg=key)
            self.assertAlmostEqual(max(p.u + p.wr for p in ps), g.L + past, delta=0.02, msg=key)

    def test_every_crest_model_is_installed(self):
        import os
        for file, high, depth in sk.CRESTS.values():
            self.assertTrue(os.path.exists(os.path.join(sk.HERE, "assets", wall_kits.kit_file(file) + ".glb")), file)
            self.assertIn(wall_kits.kit_file(file), sk.PROPS)


if __name__ == "__main__":
    unittest.main()

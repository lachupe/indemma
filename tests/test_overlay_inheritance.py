"""The one look inheritance (room_facts overlay.Inheritance, RoomLook.compose's merge) as the layout's readers use it: a field is laid
through the room's terrain, its region (its own `region`, else its area's) and its own patch, keyed fields side by side; an area's
own patch is not part of a room's look; the room's terrain is asked only where some terrain patch states a field read."""
import os
import sys
import tempfile
import types
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tests"))

from bake.layout_py import layout_found, map_catalogue, overlay_reads, rule_views
from bake.room_rules.room_facts import props_shown, world
from bake.room_rules.room_facts.overlay import Inheritance, look_patches, inherited
import test_layout_g1

KINDS = world.prop_rules()["kinds"]
SPAN = next(kind for kind in KINDS if world.is_span(kind))
PROP = next(kind for kind in KINDS if not world.is_span(kind))
AREAS = {"1": "a", "2": "a", "3": "b", "4": "a"}


def data(**sections):
    made = {"terrain": {}, "regions": {}, "areas": {}, "rooms": {}, "spaces": {}}
    made.update(sections)
    return made


def never(rid):
    raise AssertionError("the terrain of %s was asked" % rid)


LAID = data(terrain={"FIELD": {"boundaries": {"north": "stone", "south": "rock"}, "ground_color": "#808080"}},
            regions={"r": {"boundaries": {"east": "hedge"}, "path_course": {"west": "straight"}}, "q": {"path_course": {"east": "straight"}}},
            areas={"a": {"region": "r", "path_course": {"north": "straight"}}, "b": {"region": "q"}},
            rooms={"1": {"boundaries": {"north": "none"}}, "2": {"path_course": {"south": "straight"}}, "4": {"region": "q"}})


class Levels(unittest.TestCase):
    def inherit(self, fields, terrain_of):
        return Inheritance(LAID, fields, AREAS.get, terrain_of)

    def test_keyed_fields_lay_side_by_side_terrain_then_region_then_room(self):
        asked = []
        shown = self.inherit(("boundaries",), lambda rid: asked.append(rid) or "FIELD")
        self.assertEqual(shown.of("1"), {"boundaries": {"north": "none", "south": "rock", "east": "hedge"}})
        shown.of("1")
        self.assertEqual(asked, ["1"])

    def test_a_whole_field_comes_from_the_nearest_level_that_states_it(self):
        shown = self.inherit(("path_course",), never)
        self.assertEqual(shown.of("1"), {"path_course": {"west": "straight"}})
        self.assertEqual(shown.of("2"), {"path_course": {"south": "straight"}})

    def test_a_room_s_own_region_wins_over_its_area_s(self):
        self.assertEqual(self.inherit(("path_course",), never).of("4"), {"path_course": {"east": "straight"}})
        self.assertEqual(self.inherit(("path_course",), never).of("3"), {"path_course": {"east": "straight"}})

    def test_an_area_s_own_patch_is_not_part_of_the_look(self):
        self.assertNotIn("north", self.inherit(("path_course",), never).of("1")["path_course"])

    def test_the_terrain_is_asked_only_for_a_field_a_terrain_patch_states(self):
        self.assertEqual(self.inherit(("props", "note"), never).of("1"), {})

    def test_only_the_fields_asked_are_given(self):
        self.assertEqual(set(self.inherit(("boundaries",), lambda rid: "FIELD").of("2")), {"boundaries"})

    def test_the_whole_look_merge_lays_every_field(self):
        merged = inherited(look_patches(LAID, "1", "a", "FIELD"))
        self.assertEqual(merged["ground_color"], "#808080")
        self.assertEqual(merged["boundaries"], {"north": "none", "south": "rock", "east": "hedge"})


class Readers(unittest.TestCase):
    def reads(self, laid, terrain_of=never):
        layout = types.SimpleNamespace(doors=types.SimpleNamespace(portals_from={}))
        view = types.SimpleNamespace(field=lambda rid, key: AREAS[rid])
        return overlay_reads.OverlayReads(layout, types.SimpleNamespace(data=laid), view, terrain_of)

    def test_paths_read_the_region_s_course_and_boundaries(self):
        reads = self.reads(LAID, lambda rid: "FIELD")
        self.assertEqual(reads.path_course("1"), {"west": "straight"})
        self.assertEqual(reads.boundaries("2"), {"north": "stone", "south": "rock", "east": "hedge"})

    def test_a_region_s_props_show_in_its_rooms_and_a_room_suppresses_them(self):
        laid = data(regions={"r": {"props": [PROP]}}, areas={"a": {"region": "r"}}, rooms={"2": {"suppress": [PROP]}})
        reads = self.reads(laid)
        self.assertEqual(reads.room_props("1"), [PROP])
        self.assertEqual(reads.room_props("2"), [])

    def test_a_terrain_s_props_show_in_the_rooms_of_that_terrain(self):
        laid = data(terrain={"ROAD": {"props": [PROP]}})
        reads = self.reads(laid, {"1": "ROAD", "2": "FIELD"}.get)
        self.assertEqual(reads.room_props("1"), [PROP])
        self.assertEqual(reads.room_props("2"), [])


class Bridges(unittest.TestCase):
    class Rooms:
        rooms = {"1": {"name": "A Bridge"}, "2": {"name": "Old bridge"}, "3": {"name": "Field"}}

        def field(self, rid, key, fallback=""):
            return AREAS[rid] if key == "area" else fallback

    def test_a_span_said_by_the_region_or_the_terrain_makes_a_bridge(self):
        by_region = data(regions={"r": {"props": [SPAN]}}, areas={"a": {"region": "r"}})
        rooms = self.Rooms()
        self.assertEqual(layout_found.bridges_among(rooms, by_region, layout_found.props_shown(rooms, by_region, never)), ["1", "2"])
        by_terrain = data(terrain={"ROAD": {"add": [SPAN]}})
        shown = layout_found.props_shown(rooms, by_terrain, {"1": "ROAD", "2": "FIELD", "3": "ROAD"}.get)
        self.assertEqual(layout_found.bridges_among(rooms, by_terrain, shown), ["1"])
        self.assertEqual(layout_found.decks_among({"1": [["a", "b", 0]], "2": [["c", "d", 1]]}, shown), {"1": [["a", "b", 0]]})


class PropsShown(unittest.TestCase):
    OTHER = next(kind for kind in KINDS if not world.is_span(kind) and kind != PROP)
    SPAN2 = next(kind for kind in KINDS if world.is_span(kind) and kind != SPAN)

    def names(self, patch, draws_doorway=None):
        return props_shown.shown_names("1", patch, draws_doorway)

    def test_a_reading_replaces_the_prop_of_its_kind_and_a_span_replaces_a_span(self):
        baked = [{"prop": PROP}, {"prop": SPAN}, {"prop": self.OTHER}]
        self.assertEqual(self.names({"baked_props": baked, "add": [PROP + ":new"]}), [SPAN, self.OTHER, PROP + ":new"])
        self.assertEqual(self.names({"baked_props": baked, "add": [self.SPAN2]}), [PROP, self.OTHER, self.SPAN2])

    def test_listed_props_stand_in_for_the_baked_ones_and_the_hand_adds_to_either(self):
        patch = {"props": [PROP], "baked_props": [{"prop": self.OTHER}], "hand": [self.OTHER]}
        self.assertEqual(self.names(patch), [PROP, self.OTHER])

    def test_a_removed_numbered_prop_a_suppressed_name_or_kind_and_a_seeded_one_are_left_out(self):
        baked = [{"prop": PROP}, {"prop": PROP}, {"prop": self.OTHER + ":x"}, {"prop": SPAN, "origin": "seeded"}]
        self.assertEqual(self.names({"baked_props": baked, "remove": ["baked:%s#1" % PROP]}), [PROP, self.OTHER + ":x"])
        self.assertEqual(self.names({"baked_props": baked, "suppress": [self.OTHER]}), [PROP, PROP])
        self.assertEqual(self.names({"baked_props": baked, "hand": [PROP], "suppress": [PROP]}), [self.OTHER + ":x", PROP])

    def test_a_stale_fingerprint_keeps_a_removed_prop_shown(self):
        patch = {"baked_props": [{"prop": PROP, "evidence": "now"}], "remove": ["baked:%s#0" % PROP]}
        self.assertEqual(self.names(patch), [])
        patch["fingerprints"] = {"baked:%s#0" % PROP: "00000000"}
        self.assertEqual(self.names(patch), [PROP])

    def test_a_doorway_is_left_out_only_where_the_caller_says_a_place_draws_it(self):
        patch = {"baked_props": [{"prop": "archway@north"}, {"prop": PROP}]}
        self.assertEqual(self.names(patch), ["archway@north", PROP])
        self.assertEqual(self.names(patch, lambda rid, name: name == "archway@north"), [PROP])

    def test_the_room_rules_and_the_paths_decide_by_the_one_rule(self):
        patch = {"baked_props": [{"prop": PROP}, {"prop": "archway@east"}], "add": [self.SPAN2], "suppress": [PROP]}
        rules = types.SimpleNamespace(resolve=lambda rid: patch)
        rules.room_items = lambda rid: world.World.room_items(rules, rid)
        self.assertEqual(world.World.room_props(rules, "1"), ["archway@east", self.SPAN2])
        portal = {"dir": "east", "look": "model", "icon": ""}
        layout = types.SimpleNamespace(doors=types.SimpleNamespace(portals_from={"1": [portal]}))
        view = types.SimpleNamespace(field=lambda rid, key: AREAS[rid])
        reads = overlay_reads.OverlayReads(layout, types.SimpleNamespace(data=data(rooms={"1": patch})), view, never)
        self.assertEqual(reads.room_props("1"), [self.SPAN2])


class Terrain(unittest.TestCase):
    def test_the_reader_is_place_floor_s_terrain_over_the_layout(self):
        with tempfile.TemporaryDirectory() as folder:
            test_layout_g1.seed(os.path.join(folder, "map"))
            catalogue = map_catalogue.Catalogue(folder)
            catalogue.load_map(os.path.join(folder, "map"))
            frames = types.SimpleNamespace(frame_of={}, spaces={}, groups={}, cells={})
            overlay = types.SimpleNamespace(data=data(rooms={"2": {"masonry": "natural"}}), found={})
            terrain_of = rule_views.terrain_reader(catalogue, overlay, types.SimpleNamespace(frames=frames))
            self.assertEqual(terrain_of("1"), "ROAD")
            self.assertEqual(terrain_of("2"), "CAVERN")

    def test_the_spaces_view_reads_the_layout_s_frames(self):
        frames = types.SimpleNamespace(frame_of={"1": "s"}, spaces={"s": {"family": "house"}}, groups={"g": {"family": "keep"}},
                                       cells={"s": {(0, 0, 0): ["1", "2"]}})
        view = rule_views.SpacesView(types.SimpleNamespace(frames=frames))
        self.assertEqual((view.space_of("1"), view.space_of("3")), ("s", view.WORLD))
        self.assertEqual((view.family_of("s"), view.family_of("g"), view.family_of("x")), ("house", "keep", ""))
        self.assertEqual(view.space_rooms("s"), ["1", "2"])
        self.assertEqual(view.space_rooms("x"), [])


if __name__ == "__main__":
    unittest.main()

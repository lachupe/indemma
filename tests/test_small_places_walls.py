# reads: world
from __future__ import annotations

import gzip
import json
import re
import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

import place_by_hand as hand  # noqa: E402

from bake.edges import kit_face, records, way_sides  # noqa: E402
from bake.layout_py import overlay_check  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import look, wear  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from tests.test_edges_doors import door, world  # noqa: E402
from tests.test_wall_wear import World  # noqa: E402
from tools import door_fit  # noqa: E402

PLANNED_SINCE = {"101801"}
SPECS = ROOT / "tools" / "place_by_hand"
NAMES = ("small-places-walls-1228", "small-places-walls-b2-1228", "small-places-walls-b3-1228")
OVERLAYS = ROOT / "data" / "overlays"
EDGES = ROOT / "data" / "world" / "edges.json.gz"
OTHER_PEOPLES = {"elven", "silvan", "orcish", "trollish", "dwarven", "dunlending"}
CITY_KITS = {*look.CULTURE_KITS.values(), *(kit for kits in look.STATE_KITS.values() for kit in kits.values()), "numenorean-ashlar", "grey-castle",
             "tharbad_town"}
WALL_FILES = {"boards": ("board", "mahogany", "oak-panel", "log-post", "stall"), "plaster": ("plaster", "bree/wall"), "brick": ("brick",),
              "stone": ("stone", "fornost/", "numenorean/", "Numenorean", "mannish", "Mannish", "black-rock")}
UNDER_A_ROOF = {"INDOORS", "TUNNEL", "CAVERN"}
CARRIED = ("floor", "roof", "state", "culture")
ACROSS = {"east": "west", "west": "east", "north": "south", "south": "north"}
SIDE_WORD = re.compile(r"\b(north|south|east|west)", re.I)
STOREY, SKY = 4, 8


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def made_of(kit):
    wall = wall_kits.row(kit)["files"].get("wall", "")
    return {material for material, words in WALL_FILES.items() if any(word in wall for word in words)}


def faces_of(kit):
    return made_of(wall_kits.inside_kit(kit) or kit), made_of(wall_kits.outside_kit(kit))


def stone_of(kit):
    return wall_kits.kit_file(wall_kits.row(kit)["files"]["corner"]) if made_of(kit) == {"stone"} else ""


class SmallPlacesWalls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.specs = [read(SPECS / (name + ".json")) for name in NAMES]
        cls.fields = {row["room"].removeprefix("map:"): row["fields"] for spec in cls.specs for row in spec["rooms"]
                      if row["room"].removeprefix("map:") not in PLANNED_SINCE}
        cls.map = Catalogue.read(str(ROOT / "data" / "map"))
        cls.mates = {room: cls.mates_of(room) for room in cls.fields}
        cls.keys = hand.stable_keys(set(cls.fields).union(*cls.mates.values()))
        cls.layer = read(OVERLAYS / "layout_hand.json")["rooms"]
        cls.readings = read(OVERLAYS / "readings_materials.json")["rooms"]
        cls.peoples = read(OVERLAYS / "place_culture.json")["rooms"]

    @classmethod
    def terrain(cls, room):
        return cls.map.field(room, "terrain", "FIELD")

    @classmethod
    def mates_of(cls, room):
        if cls.terrain(room) not in UNDER_A_ROOF:
            return set()
        return {other for way in cls.map.exits_of(room).values() for other in way.get("outgoing", ())
                if other in cls.map.rooms and cls.terrain(other) in UNDER_A_ROOF}

    def reading(self, room):
        key = self.keys[room]
        return self.readings.get(key, {}).get("materials") or self.peoples.get(key, {}).get("materials", {})

    def patch_of(self, room):
        held = {"materials": self.reading(room), **self.layer.get(self.keys[room], {})}
        return {name: held[name] for name in ("wall_kit", "masonry", "materials") if name in held}

    def peoples_of(self, room):
        held = self.layer.get(self.keys[room], {})
        return {row.get("culture") for row in (self.peoples.get(self.keys[room], {}), self.reading(room), held, held.get("materials", {}))}

    def kit_rooms(self):
        return {room: fields["wall_kit"] for room, fields in self.fields.items() if "wall_kit" in fields}

    def stated_kits(self):
        return [(room, kit) for room, fields in self.fields.items()
                for kit in (fields.get("wall_kit"), *fields.get("wall_kits_by_side", {}).values()) if kit]

    def worn(self, room):
        w = World({room: self.patch_of(room)}, terrains={room: self.terrain(room)}, hand={room: self.fields[room]})
        family = wear.family_of(w, room, w.resolve(room))
        return family, wear.of(w, room, w.resolve(room), family)

    def test_every_line_of_the_specs_stands_in_the_hand_layer(self):
        self.assertEqual(len(self.fields), sum(len(spec["rooms"]) for spec in self.specs) - len(PLANNED_SINCE))
        for spec in self.specs:
            with self.subTest(spec=spec["name"]):
                self.assertCountEqual(read(SPECS / "applied" / (spec["name"] + ".json")), hand.stated(spec))
        for room, fields in self.fields.items():
            with self.subTest(room=room):
                line = self.layer[self.keys[room]]
                self.assertEqual({name: line.get(name) for name in fields}, fields)
                self.assertEqual(overlay_check.patch_error(line), "")

    def test_no_room_or_house_mate_is_read_as_another_people(self):
        for room, mates in self.mates.items():
            for one in (room, *sorted(mates)):
                with self.subTest(room=room, read=one):
                    self.assertEqual(self.peoples_of(one) & OTHER_PEOPLES, set())

    def test_a_line_keeps_the_floor_roof_state_and_people_of_the_reading(self):
        for room, fields in self.fields.items():
            if "materials" in fields:
                with self.subTest(room=room):
                    before, after = self.reading(room), fields["materials"]
                    self.assertEqual({name: after.get(name) for name in CARRIED}, {name: before.get(name) for name in CARRIED})
                    self.assertEqual({name: after["how"].get(name) for name in CARRIED}, {name: before.get("how", {}).get(name) for name in CARRIED})

    def test_every_kit_is_known_and_shows_no_city_wall_outside(self):
        for room, kit in self.stated_kits():
            with self.subTest(room=room, kit=kit):
                self.assertIn(kit, wall_kits.kits())
                outside = wall_kits.outside_kit(kit)
                if outside != kit:
                    self.assertNotIn(outside, CITY_KITS)

    def test_a_kit_is_of_one_material_on_both_faces(self):
        self.assertEqual(faces_of("finish_mahogany"), ({"boards"}, {"plaster"}))
        for room, kit in self.stated_kits():
            with self.subTest(room=room, kit=kit):
                inside, outside = faces_of(kit)
                self.assertEqual((len(inside), inside), (1, outside))

    def under_the_ground(self, room):
        row = self.framed.get(room)
        return row is not None and (row[STOREY] < 0 or row[SKY] == "underground" or any(above not in self.framed for above in self.map.targets(room, "up")))

    def stone_worn(self, room):
        row = self.framed.get(room)
        if room not in self.drawn or self.terrain(room) not in UNDER_A_ROOF or self.under_the_ground(room) or (row and row[SKY] == "open"):
            return ""
        kit = self.fields.get(room, {}).get("wall_kit") or self.drawn[room]
        return stone_of(kit) if kit in wall_kits.kits() else ""

    def test_joined_rooms_above_the_ground_stand_in_one_stone(self):
        self.assertEqual(stone_of("old_stone_blind"), stone_of("old_stone"))
        self.assertEqual(len({stone_of(kit) for kit in ("old_stone", "bree_stone", "fornost_ruined")}), 3)
        with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
            table = json.load(handle)
        self.framed = {room: row for frame in table["frames"].values() for room, row in frame["rooms"].items()}
        self.drawn = {edge[face]: edge["kit_" + face]["kit"] for edge in table["edges"] for face in "ab" if edge.get("kit_" + face)}
        pairs = {(room, mate) for room in self.kit_rooms() for mate in self.mates[room] if self.stone_worn(room) and self.stone_worn(mate)}
        self.assertTrue(pairs)
        for room, mate in sorted(pairs):
            with self.subTest(room=room, mate=mate):
                self.assertEqual(self.stone_worn(room), self.stone_worn(mate))

    def test_no_note_names_a_side_with_a_hidden_door(self):
        hidden = {}
        for room in self.map.rooms:
            for direction, way in self.map.exits_of(room).items():
                if direction in ACROSS and "HIDDEN" in way.get("door_flags", ()):
                    hidden.setdefault(room, set()).add(direction)
                    for other in way.get("outgoing", ()):
                        hidden.setdefault(other, set()).add(ACROSS[direction])
        self.assertTrue(set(hidden) & set(self.fields))
        for spec in self.specs:
            for row in spec["rooms"]:
                room = row["room"].removeprefix("map:")
                with self.subTest(room=room):
                    self.assertEqual({side.lower() for side in SIDE_WORD.findall(row["evidence"])} & hidden.get(room, set()), set())

    def test_a_kit_of_one_side_stands_on_that_side_alone(self):
        for room, fields in self.fields.items():
            for side in fields.get("wall_kits_by_side", {}):
                with self.subTest(room=room, side=side):
                    w = World({room: self.patch_of(room)}, terrains={room: self.terrain(room)}, hand={room: fields})
                    patch = {**w.resolve(room), "wall_kits_by_side": fields["wall_kits_by_side"]}
                    family = wear.family_of(w, room, patch)
                    worn = {one: wear.of(w, room, patch, family, side=one)["kit"] for one in ACROSS}
                    self.assertEqual(worn, {one: fields["wall_kits_by_side"].get(one, fields["wall_kit"]) for one in worn})

    def test_no_kit_sits_under_a_wall_look_that_hides_it(self):
        for room, kit in self.kit_rooms().items():
            with self.subTest(room=room):
                family, worn = self.worn(room)
                self.assertEqual((family, worn["kit"], worn["look"]), ("worked", kit, ""))

    def test_the_wall_face_wears_the_hand_kit_on_the_terrain_and_words_of_the_room(self):
        for room, kit in self.kit_rooms().items():
            terrain = self.terrain(room)
            below = bool(self.map.targets(room, "up"))
            for sky in ("open",) if terrain not in UNDER_A_ROOF else ("roofed", "underground") if below else ("roofed",):
                with self.subTest(room=room, terrain=terrain, sky=sky):
                    house = {"1": {"up": door(["2"])}, "2": {"down": door(["1"])}} if below else {"1": {}}
                    step = world(house, terrain={"1": terrain, "2": "INDOORS"}, hand={"1": self.patch_of(room)},
                                 said={"1": self.map.field(room, "description", "")})
                    with mock.patch.object(step.sky, "look_sky", return_value=sky), \
                            mock.patch.object(kit_face.wall_packs, "available", return_value=True), \
                            mock.patch.object(kit_face.boundary, "boundary", return_value={"kind": "stone"}):
                        face = kit_face.room_face(step, "1", 0, False)
                    self.assertEqual((face["kit"], face["look"], face["family"]), (kit, "", "worked"))

    def test_a_room_with_a_materials_line_wears_the_walls_it_states_and_no_kit(self):
        lined = {room: fields for room, fields in self.fields.items() if "materials" in fields}
        self.assertTrue(lined)
        for room, fields in lined.items():
            with self.subTest(room=room):
                self.assertNotIn("wall_kit", self.layer[self.keys[room]])
                family, worn = self.worn(room)
                expected = {"earth": ("natural", "earth"), "timber": ("worked", "logs")}[fields["materials"]["walls"]]
                self.assertEqual((family, worn["look"], worn["kit"]), (*expected, ""))

    def leaf_of(self, direction, line):
        back = ACROSS[direction]
        step = world({"1": {direction: door(["2"])}, "2": {back: door(["1"])}}, [("1", direction, "2")], terrain="INDOORS", hand={"1": line})
        with mock.patch.object(step.sky, "look_sky", return_value="roofed"), mock.patch.object(kit_face.wall_packs, "available", return_value=True):
            made = records.Records(step)
            made.sides()
            edge = made.emitted(next(edge for edge in made.paired() if edge["dir_a"] in ACROSS and edge["b"]))
            row = way_sides.row(step, edge)
        self.assertEqual(edge["doorway"]["kit"], line["wall_kit"])
        return row["leaf"], door_fit.misfit(row, edge)

    def test_a_named_timber_leaf_fits_the_arch_that_would_take_a_stone_one(self):
        named = [(room, direction) for room, fields in self.fields.items() for direction in fields.get("door_leaves", {})]
        self.assertTrue(named)
        for room, direction in named:
            with self.subTest(room=room):
                line = self.layer[self.keys[room]]
                leaf, misfit = self.leaf_of(direction, line)
                self.assertEqual((leaf["material"], misfit), ("timber", ""))
                self.assertEqual({Path(face["model"]["file"]).parts[-2] for face in leaf["per_face"].values()}, {"mannish"})
                bare = {name: value for name, value in line.items() if name != "door_leaves"}
                self.assertEqual(self.leaf_of(direction, bare)[0]["material"], "stone")


if __name__ == "__main__":
    unittest.main()

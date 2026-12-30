"""A room whose hand line states its wall kit (the room field `wall_kit`, FEAT.753) is baked in that kit: every wall it owns wears what the bake's rules
make of the hand line on that side (the side's own line, the roof, the place's stand-in, the retired and dwarven kits, the inside face of a paired kit),
and no bare post of the land's own way frames stands between two rooms of its space, where the kit or the ring's gate frames the way: a side the
edge bake letters as the ring's, or one it letters kit on every face that is not the land's low field wall of stone faces (side_kits.decide()).

    python3 -m unittest tests.test_hand_wall_kits_baked
"""
# reads: world
import gzip
import json
import os
import unittest

import numpy as np

from bake.edges import frames as edge_frames
from bake.inputs import pandora_survey, room_materials
from bake.room_rules import wall_kits
from bake.room_rules.room_facts import wear, words
from bake.shared import keys, mapxml, paths
from bake.side_pieces import side_pieces_file

WORLD = os.path.join(paths.ROOT, "data", "world")
EDGES = os.path.join(WORLD, "edges.json.gz")
PIECES = os.path.join(WORLD, "side_pieces.bin")
HAND = os.path.join(paths.ROOT, "data", "overlays", "layout_hand.json")
BARE = "post"


def stated():
    """(the hand rows that state a kit by overlay key, {room id: its overlay key}, the map's rooms by id)."""
    with open(HAND, encoding="utf-8") as handle:
        rows = {key: row for key, row in json.load(handle)["rooms"].items() if isinstance(row, dict) and row.get("wall_kit")}
    survey = pandora_survey.load_mmapper(mapxml.default_map())
    keyed = {str(room): key for room, key in keys.overlay_keys(survey).items() if key in rows}
    return rows, keyed, {str(room): value for room, value in survey.items()}


def worn(row, key, room, materials, frame, side, face):
    """The kits the hand line `row` puts on the face `face` of side `side`, by the bake's own rules."""
    name, description, area = (str(room.get(field, "")) for field in ("name", "desc", "area"))
    family = str(face.get("family", ""))
    kit = str((row.get("wall_kits_by_side") or {}).get(side) or row["wall_kit"])
    if face.get("roofed"):
        kit = wall_kits.under_roof(kit)
    kit = wear.local_face(frame, family, kit) or kit
    if not wall_kits.kept_as_main(area):
        stated_materials = dict(materials)
        if not words.damage_said(name, description):
            stated_materials.pop("state", None)
        hall = wall_kits.row("dwarven")
        own = {"area": area, "name": name, "description": description}
        fitted = frame in hall.get("fitted_halls", ()) or any(key in held for held in hall.get("fitted_rooms", {}).values())
        said = dict(own, own=own, town=frame, fitted=fitted)
        kit = wall_kits.renewed(family, kit, "", stated_materials, wall_kits.people_of(kit), said)[0]
    inside = wall_kits.inside_kit(kit)
    if not face.get("roofed") or not inside:
        return (kit,)
    return (kit, inside) if face.get("inner") else (inside,)


def other_walls(edges, wanted):
    """(the owned walls that wear a kit `wanted(room, side, face)` gives, those that wear another): sorted "edge room" lines."""
    kept, lost = [], []
    for edge in edges:
        for end in "ab":
            face, room = edge.get("kit_" + end), str(edge.get(end))
            if face and not face.get("of"):
                kits = wanted(room, edge.get("dir_" + end), face)
                if kits:
                    (kept if face.get("kit") in kits else lost).append("%s %s" % (edge["key"], room))
    return sorted(kept), sorted(lost)


def neighbours(frames, kits):
    """Every room of the spaces that hold a room of `kits`."""
    return {room for frame in frames.values() if any(room in kits for room in frame.get("rooms", {})) for room in frame["rooms"]}


def framed_ways(edges, frames):
    """The keys of the sides of `edges` whose way the kit or the ring's gate frames, by the letters of `frames`' room rows and the faces' causes."""
    letters = {rid: row[7] for frame in frames.values() for rid, row in frame.get("rooms", {}).items() if len(row) > 7}
    out = set()
    for edge in edges:
        said = []
        for face in filter(None, edge["key"].split("|")):
            rid, side = face.split(":")
            at = edge_frames.WAYS.index(side)
            said.append(letters.get(rid, "")[at:at + 1])
        causes = {edge[face]["cause"] for face in ("kit_a", "kit_b") if edge.get(face)}
        if edge_frames.RING in said or (said and set(said) == {edge_frames.KIT} and causes - {"stone"}):
            out.add(edge["key"])
    return out


def bare_posts(names, meshes, edge_of, mesh_of, rooms):
    """The sides between two of `rooms` with a bare post among the pieces (`edge_of`, `mesh_of`: indices into `names` and `meshes`)."""
    posts = [k for k, mesh in enumerate(meshes) if mesh == BARE]
    found = {names[k] for k in np.unique(np.asarray(edge_of)[np.isin(mesh_of, posts)])}
    return sorted(key for key in found if all(face.split(":")[0] in rooms for face in key.split("|")))


class HandWallKits(unittest.TestCase):
    def test_a_wall_in_another_kit_is_named(self):
        edges = [{"key": "1:east|2:west", "a": "1", "b": "2", "kit_a": {"kit": "logs"}, "kit_b": {"kit": "logs", "of": "1"}},
                 {"key": "1:north|", "a": "1", "b": "", "dir_a": "north", "kit_a": {"kit": "stone"}}]
        self.assertEqual(other_walls(edges, lambda room, _side, _face: ("logs",) if room == "1" else ()),
                         (["1:east|2:west 1"], ["1:north| 1"]))

    def test_a_hand_line_decides_side_by_side_and_inside_and_out(self):
        row = {"wall_kit": "havens_wall", "wall_kits_by_side": {"east": "finish_blue_plaster"}}
        inside = wall_kits.inside_kit("finish_blue_plaster")
        self.assertTrue(inside)
        for side, face, kits in (("east", {"roofed": False}, ("finish_blue_plaster",)), ("east", {"roofed": True}, (inside,)),
                                 ("east", {"roofed": True, "inner": True}, ("finish_blue_plaster", inside)),
                                 ("west", {"roofed": False}, ("havens_wall",))):
            self.assertEqual(worn(row, "", {}, {}, "", side, dict(face, family="worked")), kits, (side, face))

    def test_a_bare_post_is_found_between_two_rooms_of_the_space_only(self):
        names, meshes = ["1:north|2:south", "3:north|4:south"], ["kit/post", "post", "log"]
        self.assertEqual(bare_posts(names, meshes, [0, 0, 1, 1], [0, 2, 1, 2], {"1", "2"}), [])
        self.assertEqual(bare_posts(names, meshes, [0, 1], [1, 1], {"1", "2", "3"}), ["1:north|2:south"])
        self.assertEqual(neighbours({"camp": {"rooms": {"1": [], "2": []}}, "town": {"rooms": {"3": []}}}, {"2": "logs"}), {"1", "2"})

    def test_the_kit_frames_a_way_by_its_letters_and_the_ring_always(self):
        frames = {"camp": {"rooms": {rid: [0] * 7 + [said] for rid, said in (("1", "kkkk"), ("2", "kkkk"), ("3", "----"), ("4", "rrrr"))}}}
        built, stone = {"cause": "building"}, {"cause": "stone"}
        edges = [{"key": "1:east|2:west", "kit_a": built, "kit_b": built}, {"key": "1:south|2:north", "kit_a": stone, "kit_b": stone},
                 {"key": "1:west|3:east", "kit_a": built, "kit_b": built}, {"key": "3:north|4:south"}, {"key": "1:north|", "kit_a": built}]
        self.assertEqual(framed_ways(edges, frames), {"1:east|2:west", "3:north|4:south", "1:north|"})

    def test_every_stated_room_is_baked_in_its_kit_without_bare_posts(self):
        if not os.path.exists(EDGES) or not os.path.exists(PIECES):
            self.skipTest("no baked world")
        rows, kits, rooms = stated()
        self.assertEqual(len(kits), len(rows), "a stated room is not on the map")
        with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
            table = json.load(handle)
        frames = {room: name for name, frame in table["frames"].items() for room in frame.get("rooms", {})}
        materials = room_materials.whole()

        def wanted(room, side, face):
            key = kits.get(room)
            return worn(rows[key], key, rooms[room], materials.get(key, {}), frames.get(room, ""), side, face) if key else ()

        kept, lost = other_walls(table["edges"], wanted)
        if not kept:
            self.skipTest("the world was baked before FEAT.753's rooms (NEEDS BAKE)")
        self.assertEqual(lost, [])
        head, rec = side_pieces_file.read(PIECES)
        posted = bare_posts(head["edges"], head["meshes"], rec["edge"], rec["mesh"], neighbours(table["frames"], kits))
        self.assertEqual(sorted(framed_ways(table["edges"], table["frames"]).intersection(posted)), [])


if __name__ == "__main__":
    unittest.main()

from __future__ import annotations

import json
import os
import re
import unittest

from bake.shared import manifest

ROOT = manifest.PROJECT

DRAWING = re.compile(r"\b(ArrayMesh|ImmediateMesh|SurfaceTool|Mesh|MeshInstance3D|MultiMesh\w*|ImageTexture\w*|Texture2D\w*|Texture3D|"
                     r"ShaderMaterial|StandardMaterial3D|BaseMaterial3D|Material|Shader|Node3D|Node2D|Control|CanvasItem|Camera3D|"
                     r"Viewport|SubViewport|RenderingServer|Light3D|\w+Light3D|Label3D|Sprite\w*|GPUParticles\w*|"
                     r"InputEvent\w*|Input|AudioStream\w*|AudioServer)\b")

DRAWING_LEFT = {
    "src/shared/map/tile_store.gd": "the shell's mesh decode (decode_tile, add_batch) sits beside the header the way rules read (owns)",
    "src/shared/map/world_surface.gd": "the land's textures and their shader binding sit beside the sampler the bake reads",
    "src/shared/rooms/ground_producer.gd": "the room producer's mesh arrays (Mesh.ARRAY_* slots) the bake stores and the game attaches; it makes no mesh",
    "src/shared/rooms/room_sink.gd": "the room producer's batches by Mesh.ARRAY_* slot, their dump for the bake and their read from the store; no mesh",
    "src/shared/map/land_bind.gd": "the one binder of the land producer's inputs and its pass viewport and quad, for the game and the far harness",
}

FACT_FORMATS = {
    "grid.numbers": "numbers: cell and level sizes",
    "room.key": "format: a room's stable key",
    "map.room_table": "format: the packed room table (map.var) and its one reader",
    "exit.is_exit": "reader: MMapper's exit flags as the map file writes them",
    "exit.far": "reader: MMapper's exit targets as the map file writes them",
    "door.faces": "reader: MMapper's door flags of the two faces of a side as the map file writes them",
    "map.bake_folder": "location: the folder of the loaded map's own baked files",
    "tiles.store": "format: the baked tile store (TIL1) and its one reader",
    "shader.colour_space": "format: the shaders' sRGB-to-output colour encoding, one include for the bake's land and the game",
    "plant.drawn_height": "reader: a plant row's stated drawn height, data/props/imported_pieces.json",
    "bridge.chasm_bed": "reader: a bridge room's `under` field of data/props/bridges.json, BridgeCatalogue the one reader",
    "place.seen_across_storeys": "reader: the places of data/seen_together.json whose rooms are drawn across storeys, StoreyRead the one reader",
}

DECIDING_LEFT = {
    "way.lid": "WayShape.hatch: to become a baked way field",
    "way.rock_top": "RockSite.foot_of: to become a baked room field",
    "way.opening": "WayShape.hole: to become a baked way field",
    "plate.rim": "PlateRim: to become a baked plate field",
    "room.house_floor": "MapLayout.house_floor: to become a baked room field",
    "room.on_ground": "MapLayout.on_its_ground: to become a baked room field",
    "land.plate_cut": "GroundHeight.plate_rect: to become a baked plate field",
    "room.drawn_scale": "MapLayout.scale_of: to become a baked room field",
    "room.static_geometry": "the room producer: the bake's room_tiles step stores it, the game runs it for a room the store does not hold",
    "ground.drawn_relief": "ReliefHeight.drawn_height: the room producer draws the ground from the record's relief; the bake's ways read the same rows through its declared mirror",
    "room.dressing_rows": "DressingSite.place: the bake's room_tiles step stores each room's trees and plants, the game places a room the store does not hold",
    "dressing.player_area": "ActiveArea.allows: the walking area the placement keeps clear, read by DressingSite.place in the bake and the game",
    "dial.budget": "DistanceDial: the placement ranks every tier at once, the dial picks the tier at lay time",
    "building.far_size": "DistanceDial: one table of the dial's numbers, read by the placement and the game's far buildings",
    "prop.wall_back": "PropPlan.wall_backs: the bake's room_tiles step places a room's props with it, the game keeps to it where it searches again (PropSlots)",
    "prop.side_course": "PropPlan.course_depth: the bake's room_tiles step keeps a room's props out of its sides' hedges, rocks and fences with it",
    "tree.named": "NamedTrees.spec_of: the bake's room_tiles step places the trees a room's words name with it, the game keeps to it where it searches again (PropSlots)",
    "prop.amount_dial": "PiecePlacer.thinning: the ranks the placement keeps per kind, read by the placement and the game's props",
    "edges.baked_in_use": "BakedEdges: the edge files' reader, read by the placement's side facts in the bake and the game",
    "room.transform": "RectIndex.room_transform: where a room is drawn in the frame shown, read by the layout in the bake and the game",
    "space.display": "SpaceSchema.said_display: a space's display from the hand's words, said by the layout in the bake and the game",
    "floor.open_over_water": "RoomFloor.water_cut: to become a baked room field (the user allowed it here, 2026-12-29: Tharbad's river stays free, only bridges)",
    "bridge.deck_arms": "DeckWays: which ways a bridge's deck reaches; the bake's wall_facts step stores them with nothing found, the game works them out again for a room a find changes",
    "discovery.known_exits": "KnownExits: what a room shows of its exits, by the knowledge the map holds: none found in the bake's wall_facts step, the player's own in the game",
    "room_shell.facts": "ShellFacts.of: the bake's wall_facts step stores every room's walls with nothing found, the game works them out again for a room a find changes",
}


def _scripts(folder):
    out = []
    for base, dirs, files in os.walk(os.path.join(ROOT, folder)):
        dirs.sort()
        out += [os.path.relpath(os.path.join(base, name), ROOT).replace(os.sep, "/") for name in sorted(files) if name.endswith(".gd")]
    return out


def _named(rel, classes):
    with open(os.path.join(ROOT, rel), encoding="utf-8", errors="replace") as handle:
        text = handle.read()
    code = manifest._gd_strip(text, False)
    found = {classes[word] for word in set(re.findall(r"\b[A-Za-z_]\w+\b", code)) if word in classes}
    found |= set(manifest._GD_LOAD.findall(manifest._gd_strip(text, True)))
    found |= set(manifest._GD_EXTENDS.findall(manifest._gd_strip(text, True)))
    return {path for path in found if path.endswith(".gd") and path != rel}


def reach(entries, classes):
    parent = {rel: None for rel in entries}
    stack = list(entries)
    while stack:
        rel = stack.pop()
        if not os.path.isfile(os.path.join(ROOT, rel)):
            continue
        for named in sorted(_named(rel, classes)):
            if named not in parent:
                parent[named] = rel
                stack.append(named)
    return parent


def chain(parent, rel):
    out = [rel]
    while parent.get(out[-1]) is not None:
        out.append(parent[out[-1]])
    return " <- ".join(out)


def through_shared(entries, classes):
    shared = set(_scripts("src/shared"))
    seen = set()
    stack = []
    for rel in entries:
        for named in _named(rel, classes):
            if named in shared and named not in seen:
                seen.add(named)
                stack.append(named)
    while stack:
        for named in _named(stack.pop(), classes):
            if named in shared and named not in seen:
                seen.add(named)
                stack.append(named)
    return seen


def bake_entries():
    entries = sorted({rel for scripts in manifest.godot_scripts().values() for rel in scripts if rel.endswith(".gd")})
    return entries + [rel for rel in _scripts("bake") + _scripts("tools/found_gd") if rel not in entries]


class BakeRuntimeSeparate(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.classes = manifest._gd_classes(ROOT)

    def test_every_shared_script_is_used_by_both_sides(self):
        bake = through_shared(bake_entries(), self.classes)
        game = through_shared(_scripts("src/runtime"), self.classes)
        one_side = [("bake only " if rel in bake else "game only " if rel in game else "unused ") + rel
                    for rel in _scripts("src/shared") if not (rel in bake and rel in game)]
        self.assertEqual([], one_side)

    def test_shared_draws_nothing(self):
        drawing = {}
        for rel in _scripts("src/shared"):
            with open(os.path.join(ROOT, rel), encoding="utf-8", errors="replace") as handle:
                found = sorted(set(DRAWING.findall(manifest._gd_strip(handle.read(), False))))
            if found:
                drawing[rel] = found
        self.assertEqual([], sorted(rel for rel in drawing if rel not in DRAWING_LEFT))
        self.assertEqual([], sorted(rel for rel in DRAWING_LEFT if rel not in drawing))

    def test_shared_decides_nothing(self):
        with open(os.path.join(ROOT, "docs", "contracts", "facts.json"), encoding="utf-8") as handle:
            rows = json.load(handle)["rows"]
        owned = {row["id"] for row in rows if row["owner"].startswith("src/shared/")}
        self.assertEqual([], sorted(owned - set(FACT_FORMATS) - set(DECIDING_LEFT)))
        self.assertEqual([], sorted((set(FACT_FORMATS) | set(DECIDING_LEFT)) - owned))

    def test_the_game_reaches_no_rule(self):
        parent = reach(_scripts("src/runtime"), self.classes)
        crossing = sorted(rel for rel in parent if rel.startswith("bake/"))
        self.assertEqual([], [chain(parent, rel) for rel in crossing])

    def test_the_bake_reaches_no_runtime_script(self):
        parent = reach(bake_entries(), self.classes)
        crossing = sorted(rel for rel in parent if rel.startswith("src/runtime/"))
        self.assertEqual([], [chain(parent, rel) for rel in crossing])

    def test_shared_reaches_only_shared(self):
        parent = reach(_scripts("src/shared"), self.classes)
        self.assertEqual([], [chain(parent, rel) for rel in sorted(parent) if not rel.startswith("src/shared/")])


if __name__ == "__main__":
    unittest.main()

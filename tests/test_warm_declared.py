"""Every script of src/runtime that makes a material declares what it draws for the shader warm-up (PERF.18).

The held set of shader kinds (data/render/warm_kinds.json) is built by tools/warm_kinds_census.gd from figures, the kit
catalogues and each script's static warm_drawn(); a material made in a script that none of those reaches is compiled the
first time it is seen in play, a stall the player feels. A script that makes a material needs a warm_drawn() or a line in
HELD_ELSEWHERE or NOT_DRAWN below, with the reason.

What this cannot see: a script that has a warm_drawn() and leaves one of its own materials out (the spider webs of
terrain_dressing.gd did, until d1da054111); a listed script that begins to draw a new kind; a mesh format the rows do not
hold. Those the cold tour's "drawn but not held" counter and tests/warm_kinds_smoke.gd catch.

    python3 -m unittest tests.test_warm_declared
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUNTIME = os.path.join(ROOT, "src", "runtime")
MAKES = re.compile(
    r"StandardMaterial3D\.new\(\)|ORMMaterial3D\.new\(\)|ShaderMaterial\.new\(\)"
    r"|MaterialLibrary\.(?:standard|shaded|shaded_with|unshaded)\(")
DECLARES = re.compile(r"^static func warm_drawn\(", re.M)

HELD_ELSEWHERE = {
    "bodies/entity_view.gd": "plain StandardMaterial3D on ShapeLibrary shapes (format 23), held by the plain rows",
    "bodies/ground_items_view.gd": "plain StandardMaterial3D on ShapeLibrary shapes (format 23), held by the plain rows",
    "data/creature_catalogue.gd": "figure materials, held by the figure rows of the census",
    "features/far_ways.gd": "plain StandardMaterial3D on ShapeLibrary shapes (format 23), held by the plain rows",
    "houses/sentry_box.gd": "a plain course at format 15, declared by HouseKitCrown.warm_drawn",
    "render/cave_light.gd": "a factory: lost_toned and lost_veil are declared by RoomCeiling.warm_drawn, lost_ceiling by CaveShellDraw",
    "render/house_scans.gd": "the house scans' materials, drawn by every plan of HouseKitCrown.warm_drawn",
    "render/stand_in_mesh.gd": "declared by StandIns.warm_drawn",
    "rooms/barrier_opening.gd": "SurfaceTool mesh; plain format 7 rows hold it (format to be read on a run)",
    "rooms/barrier_rocks.gd": "plain StandardMaterial3D on a mesh with uv and normals (format 23), held by the plain rows",
    "rooms/cave_formations.gd": "declared by CaveFormationDraw.warm_drawn",
    "rooms/cave_mouth.gd": "plain StandardMaterial3D on ShapeLibrary shapes (format 23), held by the plain rows",
    "rooms/chamber.gd": "plain StandardMaterial3D on ShapeLibrary shapes (format 23), held by the plain rows",
    "rooms/field_foliage.gd": "specular 2 with vertex colours, held at formats 15, 23 and 31",
    "rooms/growth_stems.gd": "SurfaceTool mesh; plain format 7 rows hold it (format to be read on a run)",
    "rooms/low_wall_run.gd": "SurfaceTool mesh drawn in WallPieces.material; format to be read on a run",
    "rooms/model_windows.gd": "the window shader, declared by RoomWindows.warm_drawn",
    "rooms/prop_slots.gd": "plain StandardMaterial3D on ShapeLibrary shapes (format 23), held by the plain rows",
    "rooms/soil_skirt.gd": "vertex colours on the skirt mesh (format 15), held",
    "rooms/spiral_stair_steps.gd": "the palette_both shader, declared by its owner",
    "rooms/town_kit.gd": "held by the catalogue rows of the census",
    "rooms/wall_pieces.gd": "held by the catalogue rows of the census; SurfaceTool format to be read on a run",
    "rooms/way_looks/way_looks.gd": "plain courses at format 15, declared by HouseKitCrown.warm_drawn",
    "rooms/way_object.gd": "the web (alpha, two-sided) at format 23, held; the woven source is plain",
    "world/barrier_preload.gd": "builds the barrier meshes ahead, drawn in the materials of rooms/barrier_* (see them)",
    "world/chimney_depths.gd": "held: matte vertex colours at format 15, boxes at 23, OpeningDark by opening_dark",
    "world/combat_director.gd": "a tether on a box (format 23), held",
    "world/combat_group.gd": "an arrow on a prism (format 23), held",
    "world/combat_tethers.gd": "a tether on a box (format 23), held",
    "world/frame_land.gd": "the water rows of the census",
    "world/place_envelope.gd": "apron, track, brows and mist held; the dressing batches' mesh formats are to be read on a run",
    "world/side_dial.gd": "declared by SideDraw.warm_drawn",
}
NOT_DRAWN = {
    "editor/selection_marker.gd": "the editor",
    "hud/avatar_portrait.gd": "a 2D canvas shader",
    "render/feature_warm.gd": "the warm-up itself",
    "render/material_library.gd": "the library",
    "render/warm_first.gd": "the warm-up itself",
    "render/warm_materials.gd": "the warm-up itself",
}
LISTED = {**HELD_ELSEWHERE, **NOT_DRAWN}


def code_of(text):
    """`text` without whole-line comments, so a material named in one does not count."""
    return "\n".join(line for line in text.split("\n") if not line.lstrip().startswith("#"))


def scripts():
    for base, _dirs, files in os.walk(RUNTIME):
        for name in files:
            if name.endswith(".gd"):
                path = os.path.join(base, name)
                with open(path, encoding="utf-8") as handle:
                    yield os.path.relpath(path, RUNTIME).replace(os.sep, "/"), code_of(handle.read())


def makers():
    return {path: code for path, code in scripts() if MAKES.search(code)}


class MaterialsAreDeclared(unittest.TestCase):
    def test_the_rule_sees_a_maker(self):
        self.assertTrue(MAKES.search("var m := StandardMaterial3D.new()"))
        self.assertTrue(MAKES.search("MaterialLibrary.shaded_with(PATH, {})"))
        self.assertFalse(MAKES.search(code_of("# StandardMaterial3D.new()")))
        self.assertTrue(DECLARES.search("static func warm_drawn() -> Array[Dictionary]:"))

    def test_every_maker_declares_or_is_listed(self):
        loose = sorted(path for path, code in makers().items() if not DECLARES.search(code) and path not in LISTED)
        self.assertEqual(loose, [], (
            "These scripts make a material and neither declare it nor are listed: %s. Add a `static func warm_drawn() -> "
            "Array[Dictionary]` returning the real pieces the script draws (reuse the builder of the mesh and material; "
            "see TerrainDressing.warm_drawn), and add its row to data/render/warm_kinds.json where tools/warm_kinds_census.gd "
            "would sort it. Only when another script holds the kind, or it is never drawn in the world, list it in "
            "HELD_ELSEWHERE or NOT_DRAWN with the reason." % ", ".join(loose)))

    def test_the_list_holds_only_what_still_needs_it(self):
        found = makers()
        stale = sorted(path for path in LISTED if path not in found or DECLARES.search(found[path]))
        self.assertEqual(stale, [], (
            "Listed scripts that no longer make a material or now declare warm_drawn(): %s. Remove them from "
            "HELD_ELSEWHERE or NOT_DRAWN." % ", ".join(stale)))


if __name__ == "__main__":
    unittest.main()

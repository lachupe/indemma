"""Every script of src/runtime that makes a material declares what it draws for the shader warm-up (PERF.18).

The held set of shader kinds (data/render/warm_kinds.json) is built by tools/warm_kinds_census.gd from figures, the kit
catalogues and each script's static warm_drawn(); a material made in a script that none of those reaches is compiled the
first time it is seen in play, a stall the player feels. A script that makes a material needs a warm_drawn() or a line in
HELD_ELSEWHERE or NOT_DRAWN below, with the reason.

The makers it sees: StandardMaterial3D, ORMMaterial3D and ShaderMaterial made by new(), the MaterialLibrary makers
(standard, shaded, shaded_with, unshaded, textured, of_shader, see_through), RockMass, BarrierRocks and
HouseScans.piece_material(), CaveLight.lost_*() and Label3D.new().

What this cannot see: a script that has a warm_drawn() and leaves one of its own materials out (the spider webs of
terrain_dressing.gd did, until d1da054111); a listed script that begins to draw a new kind; a mesh format the rows do not
hold. Those the cold tour's "drawn but not held" counter and tests/warm_kinds_smoke.gd catch.

    python3 -m unittest tests.test_warm_declared
"""
import json
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUNTIME = os.path.join(ROOT, "src", "runtime")
MAKES = re.compile(
    r"StandardMaterial3D\.new\(\)|ORMMaterial3D\.new\(\)|ShaderMaterial\.new\(\)"
    r"|MaterialLibrary\.(?:standard|shaded|shaded_with|unshaded|textured|of_shader|see_through|faded_model)\("
    r"|RockMass\.(?:shared_material|rock_material|shell_rock|shell_face)\(|BarrierRocks\.material\(|HouseScans\.piece_material\("
    r"|CaveLight\.lost_\w+\(|Label3D\.new\(\)")
DECLARES = re.compile(r"^static func warm_drawn\(", re.M)

HELD_ELSEWHERE = {
    "bodies/nameplate.gd": "two billboard Label3D with no_depth_test, the figure row node:Label3D|1|0|1|1|0|0|0|3, held",
    "demo/creature_gallery.gd": "a billboard Label3D with no_depth_test, the figure row node:Label3D|1|0|1|1|0|0|0|3, held",
    "bodies/entity_view.gd": "plain StandardMaterial3D on ShapeLibrary shapes (format 23), held by the plain rows",
    "data/creature_catalogue.gd": "figure materials, held by the figure rows of the census",
    "features/far_ways.gd": "plain StandardMaterial3D on ShapeLibrary shapes (format 23), held by the plain rows",
    "houses/sentry_box.gd": "its slits are a plain course (HouseKitCrown.add_course sets normals only: format 7), held by the plain rows",
    "render/cave_light.gd": "a factory: lost_toned, lost_face and lost_veil are declared by RoomCeiling.warm_drawn, lost_ceiling by CaveShellDraw",
    "render/piece_surfaces.gd": "MaterialLibrary.see_through twins of held plain materials, held by ShaderWarmup.twins(); a palette shader is faded or drawn as a shell in Palette.fades(), declared by Palette.warm_drawn() and, for house_relief, HouseScans.warm_drawn()",
    "render/stand_in_mesh.gd": "declared by StandIns.warm_drawn",
    "rooms/barrier_opening.gd": "SurfaceTool mesh; plain format 7 rows hold it (format to be read on a run)",
    "rooms/cave_formations.gd": "declared by CaveFormationDraw.warm_drawn",
    "rooms/mound_model.gd": "plain StandardMaterial3D on ShapeLibrary shapes (format 23), held by the plain rows",
    "rooms/cave_mouth.gd": "plain StandardMaterial3D on ShapeLibrary shapes (format 23), held by the plain rows",
    "rooms/chamber.gd": "plain StandardMaterial3D on ShapeLibrary shapes (format 23), held by the plain rows; a ShaderMaterial wall is faded to palette_fade on the formats of Palette.fade_sources(), declared by Palette.warm_drawn() and, for house_relief, HouseScans.warm_drawn()",
    "rooms/dressed_mouth.gd": "the house wall shader on a kit doorway and leaf, declared by HouseScans.warm_drawn(); Palette.shade twins by Palette.warm_drawn()",
    "rooms/field_foliage.gd": "specular 2 with vertex colours, held at formats 15, 23 and 31",
    "rooms/growth_stems.gd": "SurfaceTool mesh; plain format 7 rows hold it (format to be read on a run)",
    "rooms/hill_door.gd": "a palette mound: its fade is declared by Palette.warm_drawn(), the depth pass of its faded twin by PortalIcon.warm_drawn(), both on the formats of Palette.fade_sources()",
    "rooms/legend_house.gd": "the house wall shader on a stored house, declared by HouseScans.warm_drawn(); its plain twins are held by the plain rows",
    "rooms/low_wall_run.gd": "SurfaceTool mesh drawn in WallPieces.material; format to be read on a run",
    "rooms/map_room_view.gd": "the shade sheet: a plain two-sided StandardMaterial3D on a ShapeLibrary plane (format 23), held by the plain rows",
    "rooms/model_windows.gd": "the window shader, declared by RoomWindows.warm_drawn",
    "rooms/prop_slots.gd": "plain StandardMaterial3D on ShapeLibrary shapes (format 23), held by the plain rows",
    "rooms/room_borders.gd": "the barrier rocks, declared by BarrierRocks.warm_drawn",
    "rooms/soil_skirt.gd": "vertex colours on the skirt mesh (format 15), held",
    "rooms/spiral_stair_steps.gd": "the palette_both shader, declared by its owner",
    "rooms/town_kit.gd": "held by the catalogue rows of the census",
    "rooms/wall_pieces.gd": "held by the catalogue rows of the census; SurfaceTool format to be read on a run",
    "rooms/way_builder.gd": "the house wall shader on a stair or arch part, declared by HouseScans.warm_drawn()",
    "rooms/sliding_panel.gd": "SurfaceTool mesh with normals only, plain StandardMaterial3D; plain format 7 rows hold it (format to be read on a run)",
    "rooms/way_lid.gd": "the ring of a plank leaf: plain boxes of HouseKitCrown.beams_mesh (normals only: format 7), held by the plain rows",
    "rooms/way_looks/way_looks.gd": "plain courses (HouseKitCrown.add_course sets normals only: format 7), held by the plain rows",
    "rooms/way_object.gd": "the web (alpha, two-sided) at format 23, held; the woven source is plain",
    "world/barrier_preload.gd": "builds the barrier meshes ahead, drawn in the materials of rooms/barrier_* (see them)",
    "world/chimney_depths.gd": "held: matte vertex colours at format 15, boxes at 23, OpeningDark by opening_dark",
    "world/combat_director.gd": "a tether on a box (format 23), held",
    "world/combat_group.gd": "an arrow on a prism (format 23), held",
    "world/combat_tethers.gd": "a tether on a box (format 23), held",
    "world/place_rime.gd": "declared by PlaceCover.warm_drawn",
    "world/side_dial.gd": "declared by SideDraw.warm_drawn",
    "rooms/stone_roof.gd": "the house wall shader on a SurfaceTool mesh (format 7), held by the house_relief row of data/render/warm_kinds.json",
}
NOT_DRAWN = {
    "hud/avatar_portrait.gd": "a 2D canvas shader",
    "render/feature_warm.gd": "the warm-up itself",
    "render/material_library.gd": "the library",
    "render/shader_warmup.gd": "the warm-up itself",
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


def shaders_with(path, seen=()):
    with open(os.path.join(ROOT, path.removeprefix("res://")), encoding="utf-8") as handle:
        for name in re.findall(r'^#include "(res://[^"]+)"', handle.read(), re.M):
            if name not in seen:
                seen = shaders_with(name, (*seen, name))
    return seen


class WindowViews(unittest.TestCase):
    FOLDER = "res://src/runtime/houses/shaders/"

    def views(self):
        names = os.listdir(os.path.join(ROOT, self.FOLDER.removeprefix("res://")))
        return sorted(name for name in names if re.fullmatch(r"view_\w+\.gdshader", name))

    def test_every_view_is_warmed_as_it_is_drawn(self):
        with open(os.path.join(ROOT, "data", "render", "warm_kinds.json"), encoding="utf-8") as handle:
            rows = json.load(handle)["kinds"]
        held = {row["m"]: row["f"] for row in rows if row["m"].startswith(self.FOLDER + "view_")}
        self.assertEqual(sorted(held), [self.FOLDER + name for name in self.views()])
        self.assertTrue(self.views())

    def test_only_a_view_shader_carries_a_view(self):
        views = {self.FOLDER + name for name in self.views()}
        carried = []
        for base, _dirs, files in os.walk(RUNTIME):
            for name in files:
                path = "res://" + os.path.relpath(os.path.join(base, name), ROOT).replace(os.sep, "/")
                if name.endswith(".gdshader") and path not in views and any(part.endswith("_view.gdshaderinc") for part in shaders_with(path)):
                    carried.append(path)
        self.assertEqual(carried, [], "A window view belongs in a view_NAME.gdshader of its own")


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
            "see TerrainDressing.warm_drawn), then run tools/warm_kinds.sh to generate data/render/warm_kinds.json; never edit "
            "that list by hand. Only when another script holds the kind, or it is never drawn in the world, list it in "
            "HELD_ELSEWHERE or NOT_DRAWN with the reason." % ", ".join(loose)))

    def test_the_list_holds_only_what_still_needs_it(self):
        found = makers()
        stale = sorted(path for path in LISTED if path not in found or DECLARES.search(found[path]))
        self.assertEqual(stale, [], (
            "Listed scripts that no longer make a material or now declare warm_drawn(): %s. Remove them from "
            "HELD_ELSEWHERE or NOT_DRAWN." % ", ".join(stale)))

    def test_no_subclass_inherits_warm_drawn_without_naming_it(self):
        src = os.path.join(ROOT, "src")
        owner_classes = set()
        owner_paths = set()
        all_scripts = []
        for base, _dirs, files in os.walk(src):
            for name in files:
                if not name.endswith(".gd"):
                    continue
                full = os.path.join(base, name)
                rel = os.path.relpath(full, ROOT).replace(os.sep, "/")
                with open(full, encoding="utf-8") as handle:
                    text = handle.read()
                all_scripts.append((rel, text))
                if "warm_drawn" in text:
                    owner_paths.add(rel)
                    match = re.search(r"^class_name\s+(\w+)", text, re.M)
                    if match:
                        owner_classes.add(match.group(1))
        inherited = []
        for rel, text in all_scripts:
            if rel in owner_paths:
                continue
            match = re.search(r"^extends\s+([^\s]+)", text, re.M)
            if not match:
                continue
            parent = match.group(1).strip('"').removeprefix("res://")
            if parent in owner_classes or parent in owner_paths:
                inherited.append(f"{rel} extends {parent}")
        self.assertEqual(inherited, [], (
            "These scripts extend a warm_drawn owner without mentioning warm_drawn, so warm_kinds_census.owner_scripts() "
            "would skip them: %s." % ", ".join(inherited)))


if __name__ == "__main__":
    unittest.main()

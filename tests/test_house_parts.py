from __future__ import annotations

import json
import unittest
from pathlib import Path

import numpy as np

from tools.house_lab import part_mesh

ROOT = Path(__file__).resolve().parents[1]
TABLE = json.loads((ROOT / "data" / "house_kit" / "parts.json").read_text(encoding="utf-8"))
MATERIALS = json.loads((ROOT / "data" / "house_kit" / "materials.json").read_text(encoding="utf-8"))["materials"]
FOLDER = ROOT / TABLE["folder"].removeprefix("res://")
NAMES = {"body", "trim", "accent"}
CAPS = {"beam": 48, "post": 150, "window": 900, "shutter_left": 200, "shutter_right": 200, "door": 600, "door_leaf": 600, "door_leaf_marble": 600, "door_leaf_peephole": 760, "door_leaf_ruined": 600, "door_leaf_wide": 600,
        "chimney": 700, "inn_sign": 850, "eave_run": 500, "eave_corner": 250, "ridge_run": 300, "hip_run": 200, "valley_run": 200, "verge_run": 250,
        "verge_foot_left": 250, "verge_foot_right": 250, "spire": 200, "gable_light": 500, "crest_bud": 240, "crest_wave": 240, "finial_bud": 240, "finial_knot": 240,
        "strut": 160, "gable_rail": 340, "gable_post": 180, "gable_arch": 340, "gable_tracery_tree": 580, "gable_tracery_star": 580, "gable_tracery_lancet": 580,
        "leaf_column": 190, "front_arch": 280, "gable_lantern": 230, "look_eave": 500, "look_window": 500,
        "fort_old_watchtower": 5200, "fort_ruined_watchtower": 8000, "fort_ranger_house": 10600, "fort_lone_lands_walls": 22000, "fort_lone_lands_keep": 28500, "fort_lone_lands_yard": 6500,
        "fort_river_fort": 18500, "fort_door": 520,
        "fort_ettenmoors_gate": 1792, "fort_loseithel_guardroom": 900, "fort_trollshaws_fortress": 9000,
        "fort_crude_camp": 1700, "fort_broken_hilltop": 550, "fort_middle_of_a_camp": 2000,
        "fort_badland_tower": 14000,
        "fort_white_tower": 9700, "fort_isengard_guardtower": 6500, "fort_dark_tower": 16300, "fort_rohan_watchtower": 13000, "fort_isen_eyot_forts": 8500, "fort_rohan_watchtower_door": 520,
        "fort_elven_mindon": 21000, "fort_elven_elostirion": 22000, "fort_elven_black_tower": 19000, "fort_elven_tree_stones": 2000, "fort_elven_black_tower_door": 520,
        "home_thatch_run_narrow": 1200, "home_thatch_run_wide": 1450, "home_thatch_gable_narrow": 950, "home_thatch_gable_wide": 1100,
        "home_thatch_half_narrow": 1050, "home_thatch_half_wide": 1250, "home_timber": 44, "home_timber_broken": 44, "home_board_wall_broken": 320, "home_fallen_boards": 420,
        "home_thatch_run_wide_torn": 1100, "home_thatch_gable_wide_torn": 850, "home_thatch_gable_wide_torn_far": 850, "home_log_wall": 320, "home_log_corner": 300, "home_log_gable": 300,
        "home_log_gable_half": 200, "home_board_wall": 170, "home_board_gable": 430, "home_board_gable_half": 470, "home_lap_wall": 180, "home_lap_gable": 240,
        "home_lap_gable_half": 150, "home_foot": 240, "home_foot_corner": 150, "home_window": 350, "home_door_frame": 300, "home_barn_door_frame": 340,
        "home_hatch": 300, "home_porch": 870, "home_dormer": 870, "home_chimney": 950, "home_wood_stack": 730, "vale_log": 100,
        "vale_thatch_couple": 10800, "vale_thatch_traveller": 6300, "vale_thatch_simple": 5600, "vale_thatch_stables": 5700, "vale_thatch_stately": 5800,
        "vale_thatch_warrior": 5700, "vale_thatch_hag": 6700, "vale_thatch_cosy": 5500, "vale_thatch_chieftain": 4700, "vale_thatch_smith": 5900, "vale_thatch_guard": 2750}
CUT_EDGE = 0.4


def files_of(name: str, spec: dict) -> list[str]:
    return spec["files"] if "files" in spec else [spec[key] for key in ("head", "course", "foot")]


def slots() -> dict:
    return {**TABLE["bays"]["slots"], **TABLE["pieces"], **TABLE["stacks"]}


def whole_thatch(name: str) -> bool:
    """A thatch made whole for one house (tools/house_lab/log_parts.py): its straw ends open at the eaves and the verges, over a closed body."""
    return name.startswith("vale_thatch_")


def open_away_from_the_cut_edge(mesh: list[dict]) -> int:
    """How many open edges lie elsewhere than along the outline of the roof's plan, where its straw is cut."""
    low, high = part_mesh.bounds(mesh)
    away = lambda spot: min(spot[0] - low[0], high[0] - spot[0], spot[2] - low[2], high[2] - spot[2])
    return sum(max(away(start), away(end)) > CUT_EDGE for start, end in part_mesh.edges_left(mesh))


class HouseParts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.meshes = {file: part_mesh.read(FOLDER / f"{file}.glb") for name, spec in slots().items() for file in files_of(name, spec)}

    def test_each_slot_names_its_surfaces(self):
        for name, spec in slots().items():
            for file in files_of(name, spec):
                found = {each["surface"] for each in self.meshes[file]}
                self.assertLessEqual(found, NAMES, file)
                if "surfaces" in spec:
                    own = ({"accent"} if name in TABLE["pieces"] else set()) | ({"body"} if spec.get("hung") else set())
                    self.assertLessEqual(found - own, set(spec["surfaces"]), file)
                else:
                    self.assertEqual(found, {"body"}, file)
            for finish in spec.get("surfaces", {}).values():
                if isinstance(finish, dict):
                    self.assertIn(finish["material"], MATERIALS)

    def test_meshes_are_closed_outward_and_within_their_cap(self):
        for name, spec in slots().items():
            for file in files_of(name, spec):
                mesh = self.meshes[file]
                if whole_thatch(name):
                    straw, middle, far = (part_mesh.within(mesh, *levels) for levels in ((-1.0, 0.5), (0.5, 0.9), (0.9, 1.0)))
                    self.assertEqual((part_mesh.open_edges(middle), part_mesh.open_edges(far)), (0, 0), file)
                    self.assertGreater(min(part_mesh.triangles(middle), part_mesh.triangles(far)), 0, file)
                    self.assertEqual(open_away_from_the_cut_edge(straw), 0, file)
                else:
                    self.assertEqual(part_mesh.open_edges(mesh), 0, file)
                self.assertEqual(part_mesh.turned_away(mesh), 0, file)
                self.assertLessEqual(part_mesh.triangles(mesh), CAPS[name], file)
                for each in mesh:
                    self.assertTrue(np.allclose(np.linalg.norm(each["normals"], axis=1), 1.0, atol=1e-3), file)
                    self.assertTrue(all(np.isfinite(each[held]).all() for held in ("vertices", "normals", "coords")), file)

    def test_bars_and_leaves_fill_the_box_they_are_stretched_from(self):
        for name in ("beam", "post", "door_leaf", "door_leaf_marble", "door_leaf_ruined", "door_leaf_wide"):
            spec = TABLE["pieces"][name]
            for file in spec["files"]:
                low, high = part_mesh.bounds(self.meshes[file])
                made = np.array(spec["made"])
                self.assertTrue(np.allclose((low + high)[:2] / 2, 0.0, atol=0.01), file)
                self.assertTrue(np.allclose((high - low)[:2], made[:2], atol=0.02), file)

    def test_no_slit_runs_through_a_whole_leaf(self):
        for name in ("door_leaf", "door_leaf_peephole", "door_leaf_wide"):
            for file in TABLE["pieces"][name]["files"]:
                self.assertEqual(part_mesh.slits(self.meshes[file], 0.001), [], file)

    def test_the_grooves_of_the_bree_leaf_are_painted_not_cut(self):
        mesh = part_mesh.read(FOLDER / "bree" / "door-leaf.glb")
        low, high = part_mesh.bounds(mesh)
        cut = {round(float(spot[0]), 3) for each in mesh for spot, normal in zip(each["vertices"], each["normals"], strict=True)
               if abs(normal[0]) > 0.3 and low[0] + 0.05 < spot[0] < high[0] - 0.05}
        self.assertEqual(cut, set())

    def test_a_picture_beside_a_model_is_the_one_the_model_holds(self):
        stale = [str(beside.relative_to(FOLDER)) for path in sorted(FOLDER.rglob("*.glb")) for name, picture in part_mesh.pictures(path)
                 for beside in path.parent.glob(f"{path.stem}_{name}.*") if beside.suffix in (".jpg", ".png") and beside.read_bytes() != picture]
        self.assertEqual(stale, [])

    def test_openings_leave_their_clear_middle_free(self):
        slot = TABLE["bays"]["slots"]["door"]
        for each in self.meshes[slot["files"][0]]:
            for corner in each["vertices"]:
                inside = abs(corner[0]) < slot["made"][0] / 2 - slot["hold"][0] and abs(corner[1]) < slot["made"][1] / 2 - slot["hold"][1]
                self.assertFalse(inside, tuple(corner))

    def test_doors_start_on_the_floor_line(self):
        for spec in [TABLE["bays"]["slots"]["door"], TABLE["pieces"]["door_leaf"], TABLE["pieces"]["door_leaf_wide"]]:
            for file in spec["files"]:
                low, _ = part_mesh.bounds(self.meshes[file])
                self.assertAlmostEqual(float(low[1]), -spec["made"][1] / 2, places=5, msg=file)

    def test_a_stack_joins_its_courses(self):
        for name, spec in TABLE["stacks"].items():
            low, high = part_mesh.bounds(self.meshes[spec["course"]])
            self.assertAlmostEqual(float(high[1] - low[1]), spec["rise"], places=4, msg=name)
            self.assertAlmostEqual(float(part_mesh.bounds(self.meshes[spec["foot"]])[0][1]), -spec["root"], places=4, msg=name)

    def test_a_middle_level_drops_small_parts_only(self):
        for name, spec in slots().items():
            for file in files_of(name, spec):
                every = part_mesh.triangles(self.meshes[file])
                bold = part_mesh.bold(self.meshes[file])
                self.assertTrue(bold == every or every * 0.3 <= bold <= every * 0.75, "%s: %d of %d" % (file, bold, every))

    def test_a_gable_light_keeps_its_window_at_the_far_level(self):
        spec = TABLE["pieces"]["gable_light"]
        self.assertEqual(spec.get("far"), ["body", "accent"])
        mesh = self.meshes[spec["files"][0]]
        far = [each for each in mesh if each["surface"] in spec["far"]]
        self.assertEqual({each["surface"] for each in far}, {"body", "accent"})
        shown = 0
        for each in far:
            corners = each["vertices"][each["triangles"]]
            way = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
            way *= np.where(np.einsum("ij,ij->i", way, each["normals"][each["triangles"]].sum(axis=1)) < 0, -1.0, 1.0)[:, None]
            way /= np.linalg.norm(way, axis=1, keepdims=True) + 1e-12
            bold = each["tones"][each["triangles"]][:, :, 3].min(axis=1) > 0.5
            shown += int((bold & (way[:, 2] > 0.95)).sum())
        self.assertGreater(shown, 20)
        self.assertLessEqual(shown, 60)
        self.assertEqual(spec["surfaces"]["accent"]["material"], "glass")

    def test_havens_open_entrances_are_closed_open_walkable_and_scoped(self):
        table = json.loads((ROOT / "data" / "house_kit" / "open_entrances.json").read_text(encoding="utf-8"))
        edges = table["edges"]
        self.assertEqual(set(edges), {"1616:east|110117:west", "1637:west|1697:east"})
        for key, entry in edges.items():
            self.assertEqual(entry["replaces"], "kit:house_parts/grey_havens/gate", key)
            path = ROOT / entry["path"].removeprefix("res://")
            mesh = part_mesh.read(path)
            self.assertEqual(part_mesh.open_edges(mesh), 0, key)
            self.assertEqual(part_mesh.turned_away(mesh), 0, key)
            self.assertLessEqual(part_mesh.triangles(mesh), 1000, key)
            lo, hi = part_mesh.bounds(mesh)
            self.assertAlmostEqual(float(lo[1]), 0.0, places=4, msg=key)
            self.assertAlmostEqual(float(hi[1]), 4.15, places=4, msg=key)
            for each in mesh:
                v = each["vertices"]
                inside = (np.abs(v[:, 0]) < 0.85 - 1e-4) & (v[:, 1] >= -1e-4) & (v[:, 1] < 3.12 - 1e-4)
                self.assertFalse(bool(inside.any()), key)
                tris = v[each["triangles"]]
                mids = tris.mean(axis=1)
                mid_in = (np.abs(mids[:, 0]) < 0.85 - 1e-4) & (mids[:, 1] >= -1e-4) & (mids[:, 1] < 3.12 - 1e-4)
                self.assertFalse(bool(mid_in.any()), key)
                uv = each["coords"]
                self.assertTrue(bool(((uv[:, 0] >= 0.32) & (uv[:, 0] <= 0.86)).all()), key)
                self.assertTrue(bool(((uv[:, 1] >= 0.02) & (uv[:, 1] <= 0.58)).all()), key)

    def test_the_held_ends_leave_a_middle_to_stretch(self):
        for name, spec in {**TABLE["bays"]["slots"], **TABLE["pieces"]}.items():
            for made, hold in zip(spec["made"], spec["hold"], strict=False):
                self.assertGreater(made / 2, hold, name)

    def test_each_accepted_size_outgrows_the_held_ends(self):
        for name, spec in TABLE["pieces"].items():
            least = [low + 2 * spec.get("grow", 0) * (axis != 1) for axis, low in enumerate(spec["size"][0])]
            for deep in list(spec.get("deep", {}).values()) or [None]:
                want = least[:2] + [deep if deep is not None else max(least[2], 0.04)]
                self.assertTrue(all(w >= 2 * h - 1e-9 for w, h in zip(want, spec["hold"], strict=False)), name)


if __name__ == "__main__":
    unittest.main()

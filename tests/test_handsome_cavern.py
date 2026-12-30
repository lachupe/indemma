# reads: world
import gzip
import json
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.cave_shell import field, mesh, space  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.cave_shell.distinct import distinct  # noqa: E402
from bake.edges import kit_face  # noqa: E402
from bake.shared import cave_arches, code_ran, keyed_table  # noqa: E402
from bake.side_pieces import side_kits  # noqa: E402
from bake.tiles import pack  # noqa: E402
from bake.tools import cave_shell_census as C  # noqa: E402

EDGES = os.path.join(ROOT, "data", "world", "edges.json.gz")
PILOT = os.path.join(ROOT, "data", "cave_shell_pilot.json")
FRAME = "space:sloping-corridor"
STOREY = -1
FLOOR_H = 4.6


def welded_edges(parts, names=mesh.HOLLOW):
    vs, ts, at = [], [], 0
    for name in names:
        if name in parts and len(parts[name][-1]):
            pv, pt = parts[name][0], np.asarray(parts[name][-1]).reshape(-1, 3)
            vs.append(pv)
            ts.append(pt + at)
            at += len(pv)
    vv, tt = np.vstack(vs), np.vstack(ts)
    _k, _a, first, _c = distinct(np.rint(vv * pack.QUANTUM).astype(np.int64))
    tt = first[tt]
    tt = tt[(tt[:, 0] != tt[:, 1]) & (tt[:, 1] != tt[:, 2]) & (tt[:, 2] != tt[:, 0])]
    edges = np.sort(np.concatenate([tt[:, [0, 1]], tt[:, [1, 2]], tt[:, [2, 0]]]), axis=1)
    uniq, _fi, _wh, count = distinct(edges)
    pos = np.zeros((first.max() + 1, 3))
    pos[first] = vv
    mid = (pos[uniq[:, 0]] + pos[uniq[:, 1]]) / 2.0
    return mid, count


class HandsomeCavern(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(PILOT, encoding="utf-8") as handle:
            cls.pilot = json.load(handle)
        with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
            cls.edges = json.load(handle)["edges"]
        cls.place = R.load(FRAME, EDGES, None, PILOT)
        cls.f = field.StoreyField(cls.place, STOREY)
        cls.parts = mesh.build(cls.f)
        cls.seams = mesh.seam_roofs(cls.f)
        cls.dome = cls.place.domes[0]

    def edge_row(self, key):
        for row in self.edges:
            if row.get("key") == key:
                return row
        raise KeyError(key)

    def test_east_opening_closes_slit_connects_faces_and_has_no_inward_cap(self):
        for name in ("floor", "walls", "walls_high", "ceiling"):
            v = self.parts[name][0]
            band = v[(v[:, 0] > 7191.0) & (-v[:, 2] >= -1074.0) & (-v[:, 2] <= -1070.0)]
            self.assertGreater(len(band), 0, name)
            self.assertGreaterEqual(float(band[:, 0].max()), 7191.98, name)
        ceil_v = self.parts["ceiling"][0]
        east_edge = ceil_v[(ceil_v[:, 0] >= 7191.98) & (-ceil_v[:, 2] >= -1074.1) & (-ceil_v[:, 2] <= -1069.9)]
        self.assertGreaterEqual(float(self.seams["8139"]["0"][1]) + FLOOR_H, float(east_edge[:, 1].max()))
        self.assertLessEqual(float((-east_edge[:, 2]).min()), -1074.0)
        self.assertGreaterEqual(float((-east_edge[:, 2]).max()), -1070.0)

        mid, count = welded_edges(self.parts)
        arch_mid = (mid[:, 0] >= 7190.8) & (mid[:, 0] < 7191.999) & (-mid[:, 2] >= -1074.0) & (-mid[:, 2] <= -1070.0)
        shell_mid, shell_count = welded_edges(self.parts, ("walls", "walls_high", "ceiling"))
        shell_arch = (shell_mid[:, 0] >= 7190.8) & (shell_mid[:, 0] < 7191.999) & (-shell_mid[:, 2] >= -1074.0) & (-shell_mid[:, 2] <= -1070.0) & (shell_mid[:, 1] > FLOOR_H + 0.2)
        self.assertGreater(int(shell_arch.sum()), 100)
        self.assertTrue((shell_count[shell_arch] == 2).all())
        self.assertTrue((count[arch_mid & (mid[:, 1] > FLOOR_H + 0.2)] == 2).all())
        east_all = (shell_mid[:, 0] >= 7190.8) & (-shell_mid[:, 2] >= -1074.0) & (-shell_mid[:, 2] <= -1070.0) & (shell_mid[:, 1] > FLOOR_H + 0.2)
        east_open = east_all & (shell_count != 2)
        self.assertTrue((np.abs(shell_mid[east_open, 0] - 7192.0) < 1e-3).all())

        for y in np.linspace(-1073.95, -1070.05, 17):
            for dh in (0.5, 2.0, 3.5, 4.4, 4.6, 5.5, 5.9):
                h = FLOOR_H + dh
                for name in ("walls", "walls_high", "ceiling"):
                    v, _n, tri = self.parts[name]
                    hit = C.segment_hits((7190.0, h, -float(y)), (7192.5, h, -float(y)), v, tri)
                    self.assertFalse(bool(hit.any()), "%s at y=%.2f h=%.2f" % (name, float(y), h))
        for h in (11.0, 12.2):
            for name in ("walls", "walls_high", "ceiling"):
                v, _n, tri = self.parts[name]
                hit = C.segment_hits((7190.0, h, 1072.0), (7192.5, h, 1072.0), v, tri)
                self.assertFalse(bool(hit.any()), "%s at h=%.1f" % (name, h))
        east_row = next(row for row in mesh.fields.closing_rows(self.f.place, self.f.storey) if row[2].id == "8139")
        runs, _gaps = mesh.jamb_runs(self.f, east_row[1], east_row[0], None, east_row[3], lap=False)
        self.assertEqual(len(runs), 2)
        self.assertLessEqual(runs[0][1], 6.0)
        self.assertGreaterEqual(runs[1][0], 10.0)

    def test_west_opening_closes_slit_connects_faces_has_no_cap_and_keeps_gate(self):
        for name in ("floor", "walls", "walls_high", "ceiling"):
            v = self.parts[name][0]
            band = v[(v[:, 0] > 7175.5) & (v[:, 0] < 7177.0) & (-v[:, 2] >= -1074.0) & (-v[:, 2] <= -1070.0)]
            self.assertGreater(len(band), 0, name)
            self.assertLessEqual(float(band[:, 0].min()), 7176.02, name)
        ceil_v = self.parts["ceiling"][0]
        west_edge = ceil_v[(ceil_v[:, 0] >= 7175.9) & (ceil_v[:, 0] <= 7176.02) & (-ceil_v[:, 2] >= -1074.0) & (-ceil_v[:, 2] <= -1070.0)]
        self.assertGreaterEqual(float(self.seams["8138"]["2"][1]) + FLOOR_H, float(west_edge[:, 1].max()))

        mid, count = welded_edges(self.parts, ("walls", "walls_high", "ceiling"))
        west_mid = (mid[:, 0] > 7176.03) & (mid[:, 0] <= 7177.2) & (-mid[:, 2] >= -1074.0) & (-mid[:, 2] <= -1070.0) & (mid[:, 1] > FLOOR_H + 0.2)
        self.assertGreater(int(west_mid.sum()), 10)
        self.assertTrue((count[west_mid] == 2).all())

        for y in np.linspace(-1073.5, -1070.5, 13):
            for dh in (0.5, 2.0, 3.5, 4.4, 5.5, 7.0):
                h = FLOOR_H + dh
                for name in ("walls", "walls_high", "ceiling"):
                    v, _n, tri = self.parts[name]
                    hit = C.segment_hits((7178.0, h, -float(y)), (7175.5, h, -float(y)), v, tri)
                    self.assertFalse(bool(hit.any()), "%s at y=%.2f h=%.2f" % (name, float(y), h))

        west_edge_row = dict(self.edge_row("8137:west|8138:east"))
        west_edge_row["doorway"] = dict(west_edge_row["doorway"])
        kit_face.framed(west_edge_row)
        self.assertEqual(west_edge_row["doorway"]["file"], "house_parts/dwarven/gate-wide")
        self.assertEqual(west_edge_row["doorway"]["piece"], "gate")

    def test_no_protruding_cheek_slabs_on_east_or_west(self):
        cave_wall_depth = abs(side_kits.box("house_parts/dwarven/cave-wall")[0][2]) * side_kits.module_depth("house_parts/dwarven/cave-wall")
        self.assertGreater(self.dome.inset, cave_wall_depth)
        for name in ("walls", "walls_high"):
            v = self.parts[name][0]
            east = v[(v[:, 0] > 7184.0) & (-v[:, 2] > -1070.0) & (-v[:, 2] <= -1065.0)]
            west = v[(v[:, 0] < 7184.0) & (v[:, 0] > 7175.5) & (-v[:, 2] > -1070.0) & (-v[:, 2] <= -1065.0)]
            west_cheek = v[(v[:, 0] < 7184.0) & (v[:, 0] > 7175.5) & (-v[:, 2] > -1067.5) & (-v[:, 2] <= -1065.0)]
            self.assertGreaterEqual(float(east[:, 0].min()), 7190.75, name)
            self.assertLessEqual(float(west[:, 0].max()), 7177.35, name)
            self.assertLessEqual(float(west_cheek[:, 0].max()), 7177.25, name)
            self.assertLessEqual(float(west[:, 1].max()), 12.75, name)
            east_slab = east[east[:, 0] < 7190.75]
            self.assertEqual(len(east_slab), 0, name)

    def test_crown_preserved_closed_and_without_cross_wall(self):
        self.assertEqual(self.dome.box, (7176.0, -1080.0, 7192.0, -1048.0))
        self.assertEqual(self.dome.hole, 0.0)
        fl, ce = mesh.heights(self.f, np.array([7184.0]), np.array([-1064.0]))
        self.assertAlmostEqual(float(ce[0] - fl[0]), 16.0, delta=0.15)
        v, _n, tri = self.parts["ceiling"]
        self.assertTrue(bool(C.segment_hits((7184.0, 5.0, 1064.0), (7184.0, 24.0, 1064.0), v, tri).any()))
        for name in ("walls", "walls_high"):
            wv, _wn, wt = self.parts[name]
            self.assertFalse(bool(C.segment_hits((7184.0, 6.0, 1067.0), (7184.0, 6.0, 1061.0), wv, wt).any()), name)
        holes, folds = mesh.loose_edges(self.f, self.parts)
        self.assertEqual((len(holes), len(folds)), (0, 0))

    def test_east_arch_shape_seam_record_and_doorway_suppression(self):
        seam = self.seams["8139"]["0"]
        self.assertEqual(len(seam), 5)
        self.assertEqual(seam[0], 4.5)
        self.assertGreaterEqual(seam[1], 7.93)
        self.assertEqual(seam[2:], [2.0, 5.93, 7.93])

        xs = np.full(9, 7192.0)
        ys = np.linspace(-1074.0, -1070.0, 9)
        fl, ce = mesh.heights(self.f, xs, ys)
        roof = mesh.roof_field(self.f, xs, ys, self.f(xs, ys), ce, mesh.SEED)
        expected = 5.93 + 2.0 * np.sqrt(np.maximum(1.0 - ((ys + 1072.0) / 2.0) ** 2, 0.0))
        np.testing.assert_allclose(roof - fl, expected, atol=0.08)

        ceil_v = self.parts["ceiling"][0]
        ea = ceil_v[(ceil_v[:, 0] >= 7191.98) & (-ceil_v[:, 2] >= -1074.0) & (-ceil_v[:, 2] <= -1070.0)]
        self.assertGreaterEqual(len(ea), 16)
        built_expected = FLOOR_H + 5.93 + 2.0 * np.sqrt(np.maximum(1.0 - ((-ea[:, 2] + 1072.0) / 2.0) ** 2, 0.0))
        np.testing.assert_allclose(ea[:, 1], built_expected, atol=0.05)

        with code_ran.step("test_cave_arches") as run:
            self.assertEqual(
                cave_arches.opening_of({"a": "8137", "dir_a": "east", "b": "8139", "dir_b": "west"}),
                {"width": 4.0, "height": 7.93, "depth": 1.1, "shape": "arch"},
            )
        seen_data = {os.path.relpath(p, ROOT).replace(os.sep, "/") for p in run.data}
        self.assertIn("data/house_kit/cave_arches.json", seen_data)
        self.assertNotIn("data/cave_shell_pilot.json", seen_data)
        east_edge_row = dict(self.edge_row("8137:east|8139:west"))
        east_edge_row["doorway"] = dict(east_edge_row["doorway"])
        self.assertEqual(east_edge_row["kind"], "open")
        self.assertEqual(east_edge_row["way_kind"], "open")
        self.assertNotIn("door", east_edge_row)
        kit_face.framed(east_edge_row)
        self.assertEqual(east_edge_row["doorway"]["piece"], "")
        self.assertEqual(east_edge_row["doorway"]["file"], "")
        self.assertEqual(east_edge_row["doorway"]["drawn"], "")
        self.assertEqual(east_edge_row["doorway"]["opening"], {"width": 4.0, "height": 7.93, "depth": 1.1, "shape": "arch"})
        self.assertEqual(side_kits.door_mesh(east_edge_row, east_edge_row["key"]), "")
        self.assertEqual(side_kits.piece_mesh(east_edge_row["doorway"], east_edge_row, east_edge_row["key"]), "")

    def test_smooth_monotonic_dome_profile(self):
        for y in (-1064.0, -1056.0):
            xs = np.linspace(7177.15, 7184.0, 28)
            ys = np.full_like(xs, y)
            fl, ce = mesh.heights(self.f, xs, ys)
            roof = mesh.roof_field(self.f, xs, ys, self.f(xs, ys), ce, mesh.SEED)
            self.assertTrue((np.diff(roof) >= -1e-6).all())
            u = np.clip(np.abs(xs - 7184.0) / (8.0 - self.dome.inset), 0.0, 1.0)
            v = np.clip(np.abs(y + 1064.0) / (16.0 - self.dome.inset), 0.0, 1.0)
            out = np.minimum(np.hypot(u, v), 1.0)
            expected = fl + 8.0 + 8.0 * np.sqrt(np.maximum(1.0 - out * out, 0.0))
            if y == -1064.0:
                np.testing.assert_allclose(roof[xs >= 7178.0], expected[xs >= 7178.0], atol=0.1)
            else:
                np.testing.assert_allclose(roof[xs >= 7179.0], expected[xs >= 7179.0], atol=0.1)

    def test_other_domes_unchanged_defaults(self):
        for name, row in self.pilot["domes"].items():
            if name == "the Handsome Cavern":
                continue
            for key in ("squareness", "fullness", "inset", "corner", "smooth", "snap_openings", "arch_openings"):
                self.assertNotIn(key, row, "%s unexpectedly sets %s" % (name, key))
        box = (0.0, 0.0, 64.0, 64.0)
        legacy = space.Dome(0, box, 30.0, 4.0)
        self.assertEqual(
            (legacy.squareness, legacy.fullness, legacy.inset, legacy.corner, legacy.smooth, legacy.snap_openings, legacy.arch_openings),
            (space.DOME_PLAN_SQUARENESS, space.DOME_SWELL_FULLNESS, 2.0, 5.0, False, False, ()),
        )
        xs = np.linspace(0.0, 64.0, 17)
        ys = np.full_like(xs, 32.0)
        u = np.abs((xs - 32.0) / 32.0)
        expected_over = (1.0 - np.minimum(u, 1.0) ** 2) ** space.DOME_SWELL_FULLNESS
        np.testing.assert_allclose(legacy.over(xs, ys), expected_over, atol=1e-12)
        self.assertEqual(field.vault_row(box), (32.0, 32.0, 30.0, 30.0, 5.0))

    def test_8139_invariants_and_shape_validation(self):
        key = "mume:4293754"
        layout_row = keyed_table.load("data/overlays/layout_hand.json")["rooms"][key]
        self.assertEqual(layout_row["masonry"], "worked")
        self.assertIs(layout_row["dressed"], True)
        ceiling_row = keyed_table.load("data/overlays/readings_ceilings.json")["rooms"][key]
        self.assertEqual(ceiling_row["ceiling_hall"], "h8139")
        self.assertEqual(ceiling_row["ceiling_rise"], 4.0)
        materials_row = keyed_table.load("data/overlays/readings_materials.json")["rooms"][key]
        self.assertEqual(materials_row["materials"]["floor_look"], "grand")

        room = R.read_map(R.default_map())["8139"]
        self.assertIn("carved", room["desc"].lower())
        self.assertIn("mosaic", room["desc"].lower())
        with open(os.path.join(ROOT, "data", "map", "rooms", "008.txt"), encoding="utf-8") as handle:
            block = handle.read().split("room mume:4293754\n", 1)[1].split("\n\n", 1)[0]
        self.assertIn("light DARK", block.splitlines())

        east_out = self.edge_row("8139:east|119834:west")
        self.assertEqual(east_out["kind"], "opening")
        self.assertEqual(east_out["way_kind"], "arch")
        self.assertNotIn("door", east_out)

        np.testing.assert_array_equal(
            mesh.in_smooth_dome(self.f, np.array([7175.9, 7184.0, 7184.0]), np.array([-1056.0, -1080.1, -1064.0])),
            np.array([0.0, 0.0, 1.0]),
        )
        base = dict(self.pilot["domes"]["the Handsome Cavern"])
        for bad in ({"squareness": 0.0}, {"fullness": -0.1}, {"inset": -0.1}, {"inset": 8.0}, {"corner": -0.1}):
            with self.assertRaises(ValueError, msg=str(bad)):
                space.domes_of(self.place.rooms, self.place.links, {"the Handsome Cavern": {**base, **bad}})


if __name__ == "__main__":
    unittest.main()

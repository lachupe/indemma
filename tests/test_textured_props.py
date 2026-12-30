from __future__ import annotations

import json
import math
import unittest
from pathlib import Path

import numpy as np

from tests.test_forlond_details import _coplanar_overlaps, _mesh_triangles
from tools.house_lab import part_mesh, rivendell_landmarks, textured_props

ROOT = Path(__file__).resolve().parents[1]
WORN = {
    "rivendell_arcade_window": "arcade-window",
    "rivendell_mirror_arcade": "mirror-arcade",
    "fornost_library_bookcase": "library-bookcase",
}
PANE, GLASS = -1.9, -1.5


def _load(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def _slot(value: float) -> str:
    return "frame" if value < -0.5 else "outer" if 0.5 < value <= 1.5 else "base"


class TexturedPropsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.imported = _load("data/props/imported_pieces.json")["pieces"]
        cls.spec = _load("data/house_kit/materials.json")
        cls.stand_ins = _load("data/render/model_stand_ins.json")["models"]
        cls.files = {key: ROOT / cls.imported[key]["path"].removeprefix("res://") for key in WORN}

    def test_every_face_finds_a_scanned_material(self) -> None:
        """The game reads the finish from the first surface's material name; one slot without a scan and the whole model falls back to flat colour."""
        layers = {layer["id"] for layer in self.spec["layers"]}
        for key, path in self.files.items():
            surfaces = part_mesh.read(path)
            self.assertEqual(len(surfaces), 1, key)
            finish = self.spec["pieces"][surfaces[0]["surface"]]
            for slot, worn in finish.items():
                if slot != "blocks":
                    self.assertIn(self.spec["materials"][worn["material"]]["layer"], layers, (key, slot))
            used = {_slot(float(value)) for value in surfaces[0]["slots"][:, 0]}
            self.assertLessEqual(used, set(finish), key)
            self.assertIn("outer", used, key)

    def test_vertex_colour_is_a_tint_over_the_scan(self) -> None:
        for key, path in self.files.items():
            tones = part_mesh.read(path)[0]["tones"]
            self.assertGreaterEqual(float(tones[:, 3].min()), 0.85, key)
            self.assertGreater(len(np.unique(tones[:, :3], axis=0)), 20, key)

    def test_only_the_window_has_lit_panes(self) -> None:
        for key, path in self.files.items():
            panes = part_mesh.read(path)[0]["slots"][:, 0] < PANE
            self.assertEqual(bool(panes.any()), key == "rivendell_arcade_window", key)

    def test_the_arcade_mirrors_are_looking_glass(self) -> None:
        """The wall shader draws UV2.x between the two marks as smooth dark glass that gives back its vertex colour; only the mirror wears it."""
        shader = (ROOT / "src/runtime/houses/shaders/house_relief.gdshaderinc").read_text(encoding="utf-8")
        self.assertIn(f"UV2.x < {GLASS} && UV2.x > {PANE}", shader)
        for key, path in self.files.items():
            surface = part_mesh.read(path)[0]
            glass = (surface["slots"][:, 0] > PANE) & (surface["slots"][:, 0] < GLASS)
            self.assertEqual(bool(glass.any()), key == "rivendell_mirror_arcade", key)
            if glass.any():
                red, _green, blue = surface["tones"][glass, :3].mean(axis=0)
                self.assertGreater(float(blue), float(red), "the glass leans blue")
                self.assertLess(float(blue), 0.3, "the glass is dark")

    def test_every_library_bookcase_shows_its_shelves_to_the_room(self) -> None:
        """The books stand on the side the shelves open to; a placement's facing is the bearing that side looks at."""
        surface = part_mesh.read(self.files["fornost_library_bookcase"])[0]
        books = surface["vertices"][surface["slots"][:, 0] < -0.5]
        self.assertGreater(float(books[:, 2].mean()), 0.0, "the shelves open on the model's +Z")
        rows = [row for room in _load("data/overlays/readings.json")["rooms"].values() for row in room.get("hand", [])
                if "fornost_library_bookcase" in row.get("pieces", [])]
        self.assertGreaterEqual(len(rows), 4)
        for row in rows:
            east, north = row["at"]
            bearing = math.radians(row["facing"])
            towards = -(math.sin(bearing) * east + math.cos(bearing) * north) / math.hypot(east, north)
            self.assertGreater(towards, 0.7, row)

    def test_closed_solids_without_flicker_that_fill_their_catalogue_box(self) -> None:
        for key, path in self.files.items():
            row, surfaces = self.imported[key], part_mesh.read(path)
            self.assertEqual((part_mesh.open_edges(surfaces), part_mesh.turned_away(surfaces)), (0, 0), key)
            self.assertEqual(_coplanar_overlaps(_mesh_triangles(path)), {}, key)
            low, high = part_mesh.bounds(surfaces)
            for extent, said in zip(high - low, (row["width"], row["height"], row["depth"]), strict=True):
                self.assertAlmostEqual(float(extent), said, delta=0.001, msg=key)
            self.assertAlmostEqual(float(low[1]), 0.0, places=4, msg=key)
            self.assertEqual(self.stand_ins[row["path"]], rivendell_landmarks.model_stand_in_row(path, row["stand_in"]), key)

    def test_the_checked_in_files_are_what_the_generator_makes(self) -> None:
        for key, name in WORN.items():
            self.assertEqual(self.files[key], textured_props.OUT_DIR / f"{name}.glb", key)
            self.assertEqual(self.files[key].read_bytes(), textured_props.build(name), key)


if __name__ == "__main__":
    unittest.main()

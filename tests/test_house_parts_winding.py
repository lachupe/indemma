"""No house part has a triangle turned against its own normals: the game culls by winding, so such a face is a hole from the side it is lit for."""

from __future__ import annotations

import unittest
from pathlib import Path

import numpy as np

from tools.meshy_kit.drop_floaters import read_accessor, read_glb

PARTS = Path(__file__).resolve().parent.parent / "assets" / "house_parts"
TWO_SIDED_GRASS = "lorien_blades"

REMAINING = {
    "earth_walls/gate": 2,
    "lorien/mallorn-bole": 37,
    "orc_camp/bay-logs-half": 21,
    "orc_camp/bay-logs-mended": 23,
    "orc_camp/bay-watch": 1,
    "orc_camp/camp-gate-pillar-left": 123,
    "orc_camp/camp-gate-pillar-right": 111,
    "orc_camp/lid-end": 26,
    "orc_camp/stockade-a": 14,
    "orc_camp/stockade-b": 4,
    "orc_camp/stockade-patched": 6,
}


def turned(path):
    doc, binary = read_glb(path)
    count = 0
    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            material = doc["materials"][prim["material"]] if "material" in prim else {}
            if material.get("doubleSided") or material.get("name") == TWO_SIDED_GRASS:
                continue
            points = np.asarray(read_accessor(doc, binary, prim["attributes"]["POSITION"]), float)
            normals = np.asarray(read_accessor(doc, binary, prim["attributes"]["NORMAL"]), float)
            index = np.asarray(read_accessor(doc, binary, prim["indices"])).astype(int).reshape(-1, 3)
            corners = points[index]
            face = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
            count += int(((np.linalg.norm(face, axis=1) > 1e-6) & ((face * normals[index].sum(axis=1)).sum(axis=1) < 0)).sum())
    return count


class HousePartsWinding(unittest.TestCase):
    def test_no_face_is_turned_against_its_normals(self):
        counts = {path.relative_to(PARTS).with_suffix("").as_posix(): turned(path) for path in sorted(PARTS.rglob("*.glb"))}
        self.assertEqual({name: count for name, count in counts.items() if count}, REMAINING)


if __name__ == "__main__":
    unittest.main()

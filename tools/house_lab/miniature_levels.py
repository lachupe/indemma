from __future__ import annotations

import argparse
import json
import re
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from tools import level_error
from tools.stale_imports import scene_bytes

OUTSIDES = "data/render/camp_outsides.json"
PIECES = "data/props/imported_pieces.json"
RUNTIME_PIECES = "src/shared/rooms/nature_kit.gd"
OUTSIDE_PIECES = "data/render/outside_pieces.json"
LEVELS = "data/render/miniature_levels.json"
BODY = "body"
WITHIN = 0.95
SPOTS = 1500
AT_ONCE = 100
FLAT = 1e-9
COMPRESSED = 1 << 29
SHORT_MOST = 65536
FLOATS = {4: 1, 10: 2, 11: 4, 12: 3, 13: 4, 14: 4, 15: 6, 16: 9, 17: 12, 18: 6, 20: 4, 45: 2, 46: 4, 47: 3, 50: 4, 51: 4, 52: 16}
WIDTHS = {32: 4, 33: 4, 35: 12, 36: 16, 37: 8, 48: 8, 49: 8, 53: 16}


class Scene:
    def __init__(self, data: bytes) -> None:
        self.data, self.at = data, 0
        for _ in range(5):
            self.number()
        self.text()
        self.at += 8
        flags = self.number()
        self.at += 8
        if flags & 8:
            self.text()
        self.at += 44
        self.names = [self.text() for _ in range(self.number())]
        for _ in range(self.number()):
            self.text()
            self.text()
            self.at += 8 if flags & 2 else 0
        self.places = [(self.text(), self.read("<Q")) for _ in range(self.number())]

    def read(self, form: str):
        value, = struct.unpack_from(form, self.data, self.at)
        self.at += struct.calcsize(form)
        return value

    def number(self) -> int:
        return self.read("<I")

    def raw(self, size: int) -> bytes:
        self.at += size
        return self.data[self.at - size:self.at]

    def text(self) -> str:
        return self.raw(self.number()).rstrip(b"\0").decode()

    def name(self) -> str:
        at = self.number()
        return self.raw(at & 0x7FFFFFFF).rstrip(b"\0").decode() if at & 0x80000000 else self.names[at]

    def value(self):
        kind = self.number()
        if kind in FLOATS:
            count = FLOATS[kind]
            found = struct.unpack(f"<{count}f", self.raw(4 * count))
            return found[0] if count == 1 else found
        if kind in WIDTHS:
            return self.raw(self.number() * WIDTHS[kind])
        if kind in (1, 42, 43):
            return None
        if kind in (2, 3, 23):
            return self.number()
        if kind in (40, 41):
            return self.read("<q" if kind == 40 else "<d")
        if kind in (5, 44):
            return self.text()
        if kind == 22:
            names, subnames = self.read("<H"), self.read("<H")
            return "/".join(self.name() for _ in range(names + (subnames & 0x7FFF)))
        if kind == 24:
            return self.link()
        if kind == 26:
            return {str(self.value()): self.value() for _ in range(self.number() & 0x7FFFFFFF)}
        if kind == 30:
            return [self.value() for _ in range(self.number() & 0x7FFFFFFF)]
        if kind == 31:
            size = self.number()
            return self.raw(size + -size % 4)[:size]
        if kind == 34:
            return [self.text() for _ in range(self.number())]
        raise ValueError(f"a value of kind {kind} in a binary scene")

    def link(self):
        kind = self.number()
        if kind == 1:
            return self.text(), self.text()
        return self.number() if kind in (2, 3) else None

    def meshes(self) -> dict[str, dict]:
        found = {}
        for _, place in self.places:
            self.at = place
            kind = self.text()
            fields = {self.name(): self.value() for _ in range(self.number())}
            if kind == "ArrayMesh" and fields.get("resource_name"):
                found[fields["resource_name"]] = fields["_surfaces"][0]
        return found


def imported(root: Path, resource: str) -> dict[str, dict] | None:
    note = root / (resource.removeprefix("res://") + ".import")
    if not note.exists():
        return None
    held = re.search(r'^path="res://(.*)"', note.read_text(), re.MULTILINE)
    file = root / held[1] if held else None
    return Scene(scene_bytes(file.read_bytes())).meshes() if file and file.exists() else None


def levels_of(surface: dict) -> list[np.ndarray]:
    count, box = surface["vertex_count"], np.array(surface["aabb"])
    if surface["format"] & COMPRESSED:
        points = np.frombuffer(surface["vertex_data"], "<u2", count * 4).reshape(count, 4)[:, :3] / 65535.0 * box[3:] + box[:3]
    else:
        points = np.frombuffer(surface["vertex_data"], "<f4", count * 3).reshape(count, 3)
    width, lods = "<u2" if count <= SHORT_MOST else "<u4", surface.get("lods") or []
    return [points[np.frombuffer(each, width)].reshape(-1, 3, 3) for each in (surface["index_data"], *lods[1::2])]


def apart(fine: np.ndarray, coarse: np.ndarray) -> float:
    coarse = coarse[np.linalg.norm(np.cross(coarse[:, 1] - coarse[:, 0], coarse[:, 2] - coarse[:, 0]), axis=1) > FLAT]
    points = np.concatenate((fine.reshape(-1, 3), level_error.places(fine)[0]))
    if len(points) > SPOTS:
        points = points[np.random.default_rng(1).choice(len(points), SPOTS, False)]
    far = np.concatenate([level_error.to_triangles(points[at:at + AT_ONCE], coarse) for at in range(0, len(points), AT_ONCE)])
    return float(np.quantile(far, WITHIN))


def part_of(mesh: str) -> str:
    return "leaf_" + mesh.split("_leaf_", 1)[1] if "_leaf_" in mesh else BODY


def measured(root: Path, entry: dict) -> dict[str, dict[str, float]] | None:
    whole = imported(root, entry["path"])
    if not whole:
        return None
    lighter = [imported(root, path) for path in entry.get("lod", [])]
    if None in lighter:
        return None
    found = {}
    for mesh, surface in whole.items():
        levels = levels_of(surface)
        if lighter:
            levels = levels[:1] + [levels_of(next(iter(each.values())))[0] for each in lighter]
        found[part_of(mesh)] = {str(len(level)): round(apart(levels[0], level), 5) if at else 0.0 for at, level in enumerate(levels)}
    return found


def used(outsides: dict) -> list[str]:
    return sorted({piece["piece"] for row in outsides.values() for piece in row.get("pieces", [])})


def piece_rows(root: Path) -> dict:
    rows = json.loads((root / PIECES).read_text())["pieces"]
    table = (root / RUNTIME_PIECES).read_text().split("const PIECES: Dictionary = {", 1)[1].split("\n}\n", 1)[0]
    for name, row in re.findall(r'^\t"([a-z0-9_]+)": (\{.*\}),$', table, re.M):
        if '"path": "res://' in row:
            rows[name] = json.loads(row)
    outside = json.loads((root / OUTSIDE_PIECES).read_text())
    rows.update({name: row for name, row in outside.items() if name != "note"})
    return rows


def main() -> None:
    ask = argparse.ArgumentParser(description="Measure how far each lighter level of the outsides' pieces lies from the whole, in the model's units")
    ask.add_argument("--root", type=Path, default=ROOT)
    root = ask.parse_args().root
    entries = piece_rows(root)
    kept = json.loads((root / LEVELS).read_text()) if (root / LEVELS).exists() else {}
    table = {}
    for piece in used(json.loads((root / OUTSIDES).read_text())):
        found = measured(root, entries[piece]) or kept.get(piece)
        if found:
            table[piece] = found
        else:
            print(f"not imported here, drawn whole: {piece}")
    (root / LEVELS).write_text(json.dumps(table, indent="\t") + "\n")


if __name__ == "__main__":
    main()

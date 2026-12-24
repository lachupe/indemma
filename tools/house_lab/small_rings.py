from __future__ import annotations

import gzip
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.inputs import hand_layers, ring_course
from bake.shared.grid import CELL_UNITS as CELL

OUT = ROOT / "data" / "house_kit" / "small_rings.json"
EDGES = ROOT / "data" / "world" / "edges.json.gz"
OVERLAYS = ROOT / "data" / "overlays"
SIDES = ("north", "south", "east", "west")
WALKED = ("drawn", "open", "opening")
KINDS = {
    "stone": {"height": 5.0, "merlon": 1.0, "over": 0.35, "thick": 1.6, "paint": ["stone", ""], "cap": ["stone", "b8b4aa"], "frame": ["stone", ""]},
    "palisade": {"height": 3.4, "point": 1.1, "pitch": 0.9, "over": 0.05, "thick": 0.6, "paint": ["plank", ""], "cap": ["plank", ""], "frame": ["plank", ""]},
}
TOWER = {"width": 7.0, "height": 8.5, "paint": ["stone", ""], "cap": ["stone", "b8b4aa"]}
FLANK = 24.0
FRONT_TOWER = 17.0
GATE = {"height": 2.8}
LEAF_PAINT = {"iron_gate": ["stone", "7a766c"]}
LEAF_WOOD = ["plank", ""]


def normal_of(a: list[float], b: list[float]) -> tuple[float, float]:
    length = ((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2) ** 0.5
    return (b[1] - a[1]) / length, -(b[0] - a[0]) / length


def stood_out(points: list[list[float]], reach: float) -> list[list[float]]:
    lines = []
    for a, b in zip(points, points[1:], strict=False):
        n = normal_of(a, b)
        lines.append(([a[0] + n[0] * reach, a[1] + n[1] * reach], [b[0] + n[0] * reach, b[1] + n[1] * reach], b[0] != a[0]))
    found = [lines[0][0]]
    for (_a, b, along_x), (c, _d, next_x) in zip(lines, lines[1:], strict=False):
        found.append([c[0] if not next_x else b[0], c[1] if next_x else b[1]] if along_x != next_x else b)
    found.append(lines[-1][1])
    return [[round(x, 3), round(z, 3)] for x, z in found]


def metres(point: tuple[float, float]) -> list[float]:
    return [round(point[0] * CELL, 3), round(-point[1] * CELL, 3)]


def on_line(segment: dict, side: str, middle: tuple[float, float]) -> list[float]:
    line = segment["a"]
    return metres((line[0], middle[1]) if side in ("east", "west") else (middle[0], line[1]))


def segment_normal(segment: dict) -> tuple[float, float]:
    return normal_of(metres(segment["a"]), metres(segment["b"]))


def pushed_out(segment: dict, at: list[float], reach: float | None = None) -> list[float]:
    n = segment_normal(segment)
    far = KINDS[segment["kind"]]["thick"] / 2 + KINDS[segment["kind"]]["over"] if reach is None else reach
    return [round(at[0] + n[0] * far, 3), round(at[1] + n[1] * far, 3)]


def segment_at(course: dict, point: tuple[float, float]) -> dict:
    return next(segment for segment in ring_course.wall_segments(course) if ring_course.on_side(segment, point))


def edges_by_room(edges: list[dict]) -> dict[tuple[str, str], list[dict]]:
    held: dict[tuple[str, str], list[dict]] = {}
    for edge in edges:
        for end in edge["key"].split("|"):
            room, _, side = end.partition(":")
            if side:
                held.setdefault((room, side), []).append(edge)
    return held


def settlements(courses: dict) -> list[str]:
    return sorted({str(row["space"]) for row in hand_layers.gems() if row.get("settlement") and str(row["space"]) in courses})


def face_of(edge: dict, room: str) -> str:
    return "a" if edge["key"].split("|")[0].partition(":")[0] == room else "b"


def covered_face(edge: dict, room: str) -> bool:
    return bool(edge.get("discovery", {}).get("covered_" + face_of(edge, room), False))


def seen_open(edge: dict, outside: str) -> bool:
    return not covered_face(edge, outside)


def leaf_of(edge: dict) -> str | None:
    door = any(edge.get("closure_" + face, {}).get("door", False) for face in ("a", "b"))
    leaf = str((edge.get("door") or {}).get("leaf", ""))
    leaf = "" if leaf == "none" else leaf
    if door and not leaf:
        return None
    return leaf


def stated_front(edge: dict, outside: list[str], fronts: dict) -> dict | None:
    for end in edge["key"].split("|"):
        room, _, side = end.partition(":")
        if (room, side) in fronts and room in outside:
            return fronts[(room, side)]
    return None


def covered_ways(frame_rows: dict[str, list], table: list[dict]) -> list[list[str]]:
    found = []
    for edge in table:
        ends = [end.partition(":")[0] for end in edge["key"].split("|")]
        if len(ends) == 2 and all(end in frame_rows for end in ends) and any(covered_face(edge, end) for end in ends):
            found.append(sorted(ends, key=int))
    return sorted(found)


def fronts_of(space: str) -> dict[str, dict]:
    found = {}
    for row in hand_layers.gems():
        spec = row.get("front")
        if row.get("settlement") and str(row["space"]) == space and isinstance(spec, dict):
            room, _, side = str(spec["exit"]).partition(" ")
            found[(room, side)] = spec
    return found


def gates_of(course: dict, frame_rows: dict[str, list], held: dict[tuple[str, str], list[dict]], fronts: dict | None = None) -> list[dict]:
    gates = []
    courses = [course]
    for segment in ring_course.wall_segments(course):
        for room, row in sorted(frame_rows.items(), key=lambda each: int(each[0])):
            for side in SIDES:
                if segment not in ring_course.walls_at(courses, row, side):
                    continue
                for edge in held.get((room, side), ()):
                    others = [end.partition(":")[0] for end in edge["key"].split("|")]
                    outside = [other for other in others if other != room]
                    front = stated_front(edge, outside, fronts or {})
                    leaf = front["leaf"] if front else leaf_of(edge)
                    if edge.get("kind") in WALKED and outside and (front or seen_open(edge, outside[0])) and leaf is not None:
                        gates.append({**({"front": {"gate": front["gate"], "tower": front["tower"]}} if front else {}), "leaf": leaf, "at": pushed_out(segment, on_line(segment, side, (row[0] + row[2] / 2, row[1] + row[3] / 2))), "side": side, "kind": segment["kind"], "room": room,
                                      "to": outside[0], "inside": outside[0] in frame_rows})
    return gates


def ring_of(courses: list[dict], frame_rows: dict[str, list], held: dict, table: list[dict] | None = None, fronts: dict | None = None) -> dict:
    runs, towers, gates = [], [], []
    for course in courses:
        for part in ring_course.parts(course):
            if part.get("kind") in KINDS:
                spec = KINDS[part["kind"]]
                points = [metres(point) for point in ring_course.points(part)]
                runs.append({"kind": part["kind"], "points": stood_out(points, spec["thick"] / 2 + spec["over"]), **spec})
        for corner in ring_course.corners(course):
            if corner.outer and "stone" in (corner.before["kind"], corner.after["kind"]):
                first, second = segment_normal(corner.before), segment_normal(corner.after)
                at = metres(corner.at)
                reach = TOWER["width"] / 2
                towers.append({"at": [round(at[0] + (first[0] + second[0]) * reach, 3), round(at[1] + (first[1] + second[1]) * reach, 3)], **TOWER})
        for point in ring_course.towers(course):
            at = metres(point)
            towers.append({"at": pushed_out(segment_at(course, point), at, TOWER["width"] / 2), **TOWER})
        gates += gates_of(course, frame_rows, held, fronts)
    for gate in gates:
        if "front" in gate:
            for tower in towers:
                if ((tower["at"][0] - gate["at"][0]) ** 2 + (tower["at"][1] - gate["at"][1]) ** 2) ** 0.5 <= FLANK:
                    tower["piece"] = gate["front"]["tower"]
                    tower["height"] = FRONT_TOWER
    return {"runs": runs, "towers": towers, "gates": [{**gate, **GATE, "frame": KINDS[gate["kind"]]["frame"], "leaf_paint": LEAF_PAINT.get(gate["leaf"], LEAF_WOOD)} for gate in gates], "covered_ways": covered_ways(frame_rows, table or [])}


def build() -> dict:
    with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    held = edges_by_room(table["edges"])
    courses = ring_course.read(OVERLAYS)
    rings = {}
    for space in settlements(courses):
        if space in courses:
            rings[space] = ring_of(courses[space], table["frames"][space]["rooms"], held, table["edges"], fronts_of(space))
    return {"schema": "small-rings-1", "rings": rings}


def main() -> None:
    doc = build()
    OUT.write_text(json.dumps(doc, separators=(",", ":")) + "\n", encoding="utf-8")
    for space, ring in doc["rings"].items():
        print(f"{space}: {len(ring['runs'])} runs, {len(ring['towers'])} towers, {len(ring['gates'])} gates")


if __name__ == "__main__":
    main()

from __future__ import annotations

import gzip
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.inputs import hand_layers, ring_course

OUT = ROOT / "data" / "house_kit" / "small_rings.json"
EDGES = ROOT / "data" / "world" / "edges.json.gz"
OVERLAYS = ROOT / "data" / "overlays"
CELL = 16.0
SIDES = ("north", "south", "east", "west")
WALKED = ("drawn", "open", "opening")
KINDS = {
    "stone": {"height": 9.0, "thick": 1.6, "paint": ["stone", ""], "cap": ["stone", "b8b4aa"]},
    "palisade": {"height": 4.8, "thick": 0.6, "paint": ["plank", ""], "cap": ["plank", ""]},
}
TOWER = {"width": 9.0, "height": 13.5, "paint": ["stone", ""], "cap": ["stone", "b8b4aa"]}
GATE = {"height": 5.6, "paint": ["oak", "3b2a1e"], "frame": ["timber", ""]}


def metres(point: tuple[float, float]) -> list[float]:
    return [round(point[0] * CELL, 3), round(-point[1] * CELL, 3)]


def on_line(segment: dict, side: str, middle: tuple[float, float]) -> list[float]:
    line = segment["a"]
    return metres((line[0], middle[1]) if side in ("east", "west") else (middle[0], line[1]))


def edges_by_room(edges: list[dict]) -> dict[tuple[str, str], list[dict]]:
    held: dict[tuple[str, str], list[dict]] = {}
    for edge in edges:
        for end in edge["key"].split("|"):
            room, _, side = end.partition(":")
            if side:
                held.setdefault((room, side), []).append(edge)
    return held


def settlements() -> list[str]:
    return sorted({str(row["space"]) for row in hand_layers.gems() if row.get("settlement") and (row.get("enclosure") or {}).get("kind") == "wall"})


def gates_of(course: dict, frame_rows: dict[str, list], held: dict[tuple[str, str], list[dict]]) -> list[dict]:
    gates = []
    courses = [course]
    for segment in ring_course.wall_segments(course):
        for room, row in sorted(frame_rows.items(), key=lambda each: int(each[0])):
            for side in SIDES:
                if segment not in ring_course.walls_at(courses, row, side):
                    continue
                for edge in held.get((room, side), ()):
                    others = [end.partition(":")[0] for end in edge["key"].split("|")]
                    outside = [other for other in others if other != room and other not in frame_rows]
                    if edge.get("kind") in WALKED and outside:
                        gates.append({"at": on_line(segment, side, (row[0] + row[2] / 2, row[1] + row[3] / 2)), "side": side, "kind": segment["kind"], "room": room,
                                      "to": outside[0]})
    return gates


def ring_of(courses: list[dict], frame_rows: dict[str, list], held: dict) -> dict:
    runs, towers, gates = [], [], []
    for course in courses:
        for part in ring_course.parts(course):
            if part.get("kind") in KINDS:
                runs.append({"kind": part["kind"], "points": [metres(point) for point in ring_course.points(part)], **KINDS[part["kind"]]})
        for corner in ring_course.corners(course):
            if corner.outer and "stone" in (corner.before["kind"], corner.after["kind"]):
                towers.append({"at": metres(corner.at), **TOWER})
        towers += [{"at": metres(point), **TOWER} for point in ring_course.towers(course)]
        gates += gates_of(course, frame_rows, held)
    return {"runs": runs, "towers": towers, "gates": [{**gate, **GATE} for gate in gates]}


def build() -> dict:
    with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    held = edges_by_room(table["edges"])
    courses = ring_course.read(OVERLAYS)
    rings = {}
    for space in settlements():
        if space in courses:
            rings[space] = ring_of(courses[space], table["frames"][space]["rooms"], held)
    return {"schema": "small-rings-1", "rings": rings}


def main() -> None:
    doc = build()
    OUT.write_text(json.dumps(doc, separators=(",", ":")) + "\n", encoding="utf-8")
    for space, ring in doc["rings"].items():
        print(f"{space}: {len(ring['runs'])} runs, {len(ring['towers'])} towers, {len(ring['gates'])} gates")


if __name__ == "__main__":
    main()

import argparse
import json
import math
from collections import Counter
from pathlib import Path

from bake.shared import way_shape
from bake.shared.paths import ROOT
from bake.tools import vertical_ways_census, ways_census
from bake.ways import way_encode, way_records


def plan_box(frame, direction, anchor, local):
    rect = way_shape.turned_rect(local, (0, 0, 0), way_shape.exit_turn(direction, anchor))
    offsets = way_encode.offsets(rect, (0, 0))
    return way_records.placed({"at": anchor["at"], "box": offsets}, "box", frame)


def nominal_opening(direction, anchor, frame):
    if direction == "up":
        local = way_shape.footprint(anchor)
        surface = "ceiling"
    else:
        local = way_shape.hole(anchor)
        surface = "floor"
    if not way_shape.rect_has_area(local):
        return None
    opening = {
        "surface": surface,
        "round_rule": direction == "down" and way_shape.round_hole(anchor),
        "local_size": [float(x) for x in local[2:]],
        "plan_bounds": plan_box(frame, direction, anchor, local),
    }
    if anchor.get("way_door") and way_shape.drawn_room_end(anchor):
        if direction == "down":
            cover = way_shape.rect_grow(local, way_shape.opening_margin())
            opening["base_hatch_bounds"] = plan_box(frame, direction, anchor, cover)
        else:
            hatches = way_shape.rows("hatches")
            opening["upper_lid_rule"] = hatches["up"].get(anchor["way"], hatches["other"])
    return opening


def end_report(rooms, records, room, direction, far):
    end = records.get(room, {}).get(direction)
    result = {"room": room, "direction": direction}
    if not end:
        return result | {"status": "missing record"}
    if end.get("far") and end["far"] != far:
        return result | {"status": "different destination", "far": end["far"]}
    if room not in rooms.rect:
        return result | {"status": "missing frame"}
    frame = rooms.way_frame(room)
    area, west, south, width, depth, storey = rooms.rect[room]
    anchor = way_encode.decode(end, direction)
    reservation = way_records.hole_box(end, frame)
    spot = frame.in_plan(end["at"])
    arrival = end.get(way_encode.ARRIVE_OFF)
    result.update(
        status="matched" if end.get("far") else "no recorded destination",
        far=end.get("far"),
        name=end.get("room_name"),
        frame=area,
        storey=storey,
        room_cells=[west, south, width, depth],
        scale=frame.scale,
        fitting=end.get("way"),
        material=anchor.get("way_material"),
        evidence=anchor.get("way_evidence"),
        door=anchor.get("way_door"),
        local_at=end["at"],
        local_size=end["size"],
        facing=end["facing"],
        anchor=spot,
        support_local=end.get("support"),
        piece=way_records.piece_box(direction, end, frame),
        reservation=reservation,
        nominal=nominal_opening(direction, anchor, frame) if reservation else None,
        mouth=way_records.arrow_spot(end, frame) if way_records.arrow_of(end) else None,
        arrival=tuple(spot[i] + frame.shape(arrival[i]) for i in (0, 1)) if arrival else None,
    )
    for key in ("branch", "placed_by", "owns_prop", "column", "column_apart", "reach", "reach_by", "floor_rise", "arrow", "ground", "shell_cut", "hand", "plate_fit"):
        if key in end:
            result[key] = end[key]
    return result


def spans(a, b):
    return [min(a[i+2], b[i+2]) - max(a[i], b[i]) for i in (0, 1)]


def compare(edge, ends):
    if set(ends) != {"up", "down"} or edge["one_way"] or edge["disagree"]:
        return {"screen": "not reciprocal"}
    up, down = ends["up"], ends["down"]
    if up["status"] != "matched" or down["status"] != "matched":
        return {"screen": "unmatched record"}
    if up["frame"] != down["frame"]:
        return {"screen": "different frames"}
    if up["ground"] or down["ground"] or not up["reservation"] or not down["reservation"]:
        return {"screen": "other geometry"}
    overlap = spans(up["reservation"], down["reservation"])
    result = {
        "screen": "overlap" if min(overlap) > 0 else "separate",
        "anchor_distance": math.dist(up["anchor"], down["anchor"]),
        "reservation_spans": overlap,
    }
    if up["nominal"] and down["nominal"]:
        result["nominal_spans"] = spans(up["nominal"]["plan_bounds"], down["nominal"]["plan_bounds"])
    return result


def pair_report(edge, rooms, records):
    ends = {}
    for here, there in (("a", "b"), ("b", "a")):
        direction = edge["dir_" + here]
        if direction and edge[here]:
            ends[direction] = end_report(rooms, records, edge[here], direction, edge[there])
    row = {k: edge[k] for k in ("key", "kind", "kind_source", "material", "door", "hidden", "one_way", "disagree", "culture")}
    return row | {"ends": ends, "comparison": compare(edge, ends)}


def catalogue(world, selected):
    records = way_records.read(way_records.path_in(world))["ends"]
    rooms = vertical_ways_census.Rects(world)
    edges = ways_census.census(world, footprint=False)
    pairs = [pair_report(edge, rooms, records) for edge in edges if not selected or edge["a"] in selected or edge["b"] in selected]
    return {
        "geometry": "Stored plan units east and north. Bounds west, south, east, north. Nominal bounds use current shape rules, not rendered meshes.",
        "counts": Counter(pair["comparison"]["screen"] for pair in pairs),
        "pairs": pairs,
    }


def display(value):
    if isinstance(value, float):
        return round(value, 6)
    if isinstance(value, dict):
        return {k: display(v) for k, v in value.items()}
    if isinstance(value, list | tuple):
        return [display(v) for v in value]
    return value


def main():
    parser = argparse.ArgumentParser(description="Catalogue both ends of each baked vertical connection. See docs/manual/way-pairs.md.")
    parser.add_argument("--world", type=Path, default=Path(ROOT) / "data" / "world")
    parser.add_argument("--room", action="append", default=[], help="show connections touching this room (repeatable, default all)")
    args = parser.parse_args()
    print(json.dumps(display(catalogue(args.world, set(args.room))), ensure_ascii=False, indent=2, allow_nan=False))


if __name__ == "__main__":
    main()

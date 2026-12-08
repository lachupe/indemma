import argparse
import json
import math
import re
import sys
from collections import defaultdict
from pathlib import Path
from tempfile import TemporaryDirectory

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake import exit_rule, map_seed, paths, vocab
from bake.drawn_sides import EPS, DrawnLayout
from tools.accept import request_block, rooms_in_text
from tools.task_index import read_title

WORLD = ""
DISPLAY_MODES = {"group", "hidden", "instance", "legendhome", "miniature", "portal"}
DIRECTIONS = vocab.letters()
ROOM_KEY = r"(?<![\w.:/-])(?:map|mm|mume):[0-9]+(?![\w:/-]|\.\d)"
ROOM_IDS = re.compile(
    r"\b(?:rooms?(?:\s+ids?|\s*/\s*stable\s+keys)?|mmapper)(?:\s*[:=]\s*|\s+)\[?\s*"
    r"(#?[0-9]+(?:\s*[,/]\s*#?[0-9]+)*)(?![\w:/-]|\.\d)",
    re.IGNORECASE,
)


def vector_pair(value):
    a, b = value.strip("()").split(",")
    return float(a), float(b)


def room_reference(value, map_rooms, rooms_by_key):
    reference = str(value).strip()
    if reference in rooms_by_key:
        return rooms_by_key[reference].id
    reference = reference.removeprefix("map:")
    if reference.isascii() and reference.isdecimal():
        room_id = int(reference)
        if room_id in map_rooms:
            return room_id
    return None


def hand_references(layer):
    rooms = layer.get("rooms", {})
    if isinstance(rooms, dict):
        yield from rooms
    else:
        for line in rooms:
            yield line["room"]
    for space in layer.get("spaces", {}).values():
        for field in ("rooms", "members", "add", "remove"):
            yield from space.get(field, ())


def hand_rooms(root, hand, map_rooms, rooms_by_key):
    references = set(hand_references(hand))
    for spec in (root / "tools/place_by_hand").glob("*.json"):
        references.update(hand_references(paths.read_json(spec)))
    return {room_reference(ref, map_rooms, rooms_by_key) for ref in references}


def ticket_references(body, room_names):
    prose = re.sub(r"^```json\n.*?^```[^\S\n]*$", "", body, flags=re.MULTILINE | re.DOTALL)
    yield from re.findall(ROOM_KEY, prose)
    yield from rooms_in_text(prose, room_names)
    for match in ROOM_IDS.finditer(prose):
        yield from re.findall(r"[0-9]+", match[1])
    request = request_block(body)
    context = request.get("context")
    if isinstance(context, dict):
        for field in ("current_room", "viewed_room"):
            yield context.get(field, "")
    captured_rooms = request.get("rooms")
    if not isinstance(captured_rooms, list):
        return
    for room in captured_rooms:
        if isinstance(room, dict):
            yield room.get("key", "")
            yield room.get("map_id", "")


def room_mapedits(root, selected, map_rooms, rooms_by_key):
    by_room = defaultdict(set)
    titles = {}
    names = {str(room_id): map_rooms[room_id].first("name", "") for room_id in selected}
    for record in (root / "docs/tasks/backlog/mapedits").glob("MAPEDIT.*.md"):
        start, _, rest = record.read_text(encoding="utf-8").partition("\n")
        if start != "---":
            continue
        front, end, body = rest.partition("\n---\n")
        status = re.search(r'^status:\s*"?([a-z-]+)"?[ \t]*$', front, re.MULTILINE)
        if not end or not status or status[1] in {"done", "superseded"}:
            continue
        affected = {room_reference(ref, map_rooms, rooms_by_key) for ref in ticket_references(body, names)}
        affected.intersection_update(selected)
        if affected:
            title = read_title(body).removeprefix(f"{record.stem} — ").strip()
            if title:
                titles[record.stem] = title
            for room_id in affected:
                by_room[room_id].add(record.stem)
    return by_room, titles


def space_names(spaces, hand, root):
    found = paths.read_json(root / "data/overlays/found.json", missing_ok=True, default={})
    for space_id, record in spaces.items():
        display = record.get("display", "")
        name = hand.get("spaces", {}).get(space_id, {}).get("name")
        name = name or found.get("spaces", {}).get(space_id, {}).get("name")
        yield space_id, name or (display if display not in DISPLAY_MODES else "")


def box_bounds(query):
    if "," not in query:
        return None
    try:
        values = [float(part) for part in query.split(",")]
    except ValueError:
        return None
    if len(values) not in (4, 6) or not all(map(math.isfinite, values)):
        raise ValueError("use a box x1,y1,x2,y2[,z1,z2] with finite coordinates")
    x1, y1, x2, y2, *levels = values
    return [min(x1, x2), min(y1, y2), max(x1, x2), max(y1, y2), *sorted(levels)]


def resolve_open(request, spaces, map_rooms, hand, root):
    query = request.strip()
    folded = query.casefold()
    if query in spaces:
        return {"requested": request, "kind": "space", "id": query}

    matches = [(space_id, name) for space_id, name in space_names(spaces, hand, root) if name and name.casefold() == folded]
    if len(matches) > 1:
        choices = ", ".join(sorted(space_id for space_id, _ in matches))
        raise ValueError(f"multiple spaces named {query!r}. Choose a space id from {choices}")
    if matches:
        space_id, name = matches[0]
        return {"requested": request, "kind": "space", "id": space_id, "name": name}

    slug = re.sub(r"[^a-z0-9]+", "-", query.lower()).strip("-")
    space_id = f"space:{slug}"
    if space_id in spaces:
        return {"requested": request, "kind": "space", "id": space_id}

    for room in map_rooms.values():
        area = room.first("area", "")
        if area and area.casefold() == folded:
            return {"requested": request, "kind": "area", "name": area}

    box = box_bounds(query)
    if box is not None:
        return {"requested": request, "kind": "box", "box": box}
    raise ValueError(f"unknown space or area {query!r}. Use a space id, name, or box")


def in_box(box, x, y, storey):
    x1, y1, x2, y2, *levels = box
    return x1 <= x <= x2 and y1 <= y <= y2 and (not levels or levels[0] <= storey <= levels[1])


def selected_rooms(layout_rooms, opened, frame_id, map_rooms):
    selected = {}
    realised_outside = False
    for room_id in sorted(layout_rooms, key=int):
        frame, space, centre, storey, size, realised = layout_rooms[room_id]
        if frame != frame_id:
            realised_outside |= realised and space == frame_id
            continue
        x, y = vector_pair(centre)
        if opened["kind"] == "box" and not in_box(opened["box"], x, y, storey):
            continue
        number = int(room_id)
        if number not in map_rooms:
            raise ValueError(f"layout room {room_id} is missing from the map seed")
        room = map_rooms[number]
        if opened["kind"] == "area" and room.first("area", "").casefold() != opened["name"].casefold():
            continue
        w, h = vector_pair(size)
        selected[number] = {"key": room.key, "id": room_id, "name": room.first("name", ""), "terrain": room.first("terrain", ""),
                            "x": x, "y": y, "storey": storey, "w": w, "h": h, "space": space}
    if not selected and realised_outside:
        raise ValueError(f"space {frame_id!r} is realised in another frame. The dump only has its drawn positions")
    return selected


def footprints_overlap(first, second):
    x, y, w, h = first
    tx, ty, tw, th = second
    return min(x + w, tx + tw) - max(x, tx) > EPS and min(y + h, ty + th) - max(y, ty) > EPS


def exit_touches(drawn, room_id, target, direction):
    if direction not in "ud":
        return target in drawn.beside(room_id, direction)
    if drawn.cell(target)[2] - drawn.cell(room_id)[2] != (1 if direction == "u" else -1):
        return False
    return footprints_overlap(drawn.rect(room_id), drawn.rect(target))


def drawn_layout(rooms):
    cells = {room_id: (room["x"], room["y"], room["storey"]) for room_id, room in rooms.items()}
    rects = {room_id: (r["x"] - r["w"] / 2, r["y"] - r["h"] / 2, r["w"], r["h"]) for room_id, r in rooms.items()}
    return DrawnLayout(cells, rects)


def selected_exits(rooms, map_rooms):
    drawn = drawn_layout(rooms)
    for room_id, room in rooms.items():
        for way in map_rooms[room_id].exits:
            direction = DIRECTIONS.get(way.dir)
            if direction is None:
                continue
            targets = exit_rule.targets(way.flags, (int(target) for target in way.to), rooms)
            for target in dict.fromkeys(targets):
                if target != room_id:
                    yield {"from": room["key"], "to": rooms[target]["key"], "dir": direction,
                           "ud": direction in "ud", "touching": exit_touches(drawn, room_id, target, direction)}


def export_layout(layout_path, request, map_path=None, *, root=Path(paths.ROOT)):
    layout = paths.read_json(layout_path)
    seed = map_seed.read_cached(map_path if map_path is not None else paths.map_path())
    map_rooms = seed.by_id()
    rooms_by_key = seed.by_key()
    hand = paths.read_json(root / "data/overlays/layout_hand.json", missing_ok=True, default={})
    opened = resolve_open(request, layout["spaces"], map_rooms, hand, root)
    is_space = opened["kind"] == "space"
    frame_id = opened["id"] if is_space else WORLD
    rooms = selected_rooms(layout["rooms"], opened, frame_id, map_rooms)
    mapedit_titles = {}
    if rooms:
        hand_ids = hand_rooms(root, hand, map_rooms, rooms_by_key)
        mapedits, mapedit_titles = room_mapedits(root, rooms, map_rooms, rooms_by_key)
        for room_id, room in rooms.items():
            room["hand"] = room_id in hand_ids
            room["mapedits"] = sorted(mapedits[room_id], key=lambda ticket: int(ticket.split(".")[1]))
    return {"open": opened, "frame": {"id": frame_id, "kind": "space" if is_space else "world", "grid": 1.0},
            "rooms": list(rooms.values()), "exits": list(selected_exits(rooms, map_rooms)),
            "storeys": sorted({r["storey"] for r in rooms.values()}), "mapedit_titles": mapedit_titles}


def main(argv=None):
    parser = argparse.ArgumentParser(description="Export a frame of the game's resolved layout for the layout editor")
    parser.add_argument("--layout", required=True, type=Path)
    parser.add_argument("--open", required=True, dest="request")
    parser.add_argument("--map", dest="map_path")
    parser.add_argument("--out", type=Path)
    args = parser.parse_args(argv)
    try:
        result = export_layout(args.layout, args.request, args.map_path)
        document = json.dumps(result, ensure_ascii=False) + "\n"
        if args.out is None:
            sys.stdout.write(document)
        else:
            with TemporaryDirectory(dir=args.out.parent, prefix=".layout-export-") as directory:
                temporary = Path(directory) / args.out.name
                temporary.write_text(document, encoding="utf-8")
                temporary.replace(args.out)
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    main()

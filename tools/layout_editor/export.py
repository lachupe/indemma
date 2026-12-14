import argparse
import json
import math
import re
import sys
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path
from tempfile import TemporaryDirectory

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.inputs import overlay_layer
from bake.shared import found_layer
from bake.shared import exit_rule, map_seed, paths, vocab
from bake.rooms.drawn_sides import EPS, DrawnLayout
from tools.accept import request_block, rooms_in_text
from tools.hand_room_lines import HAND_PATH, OWNER, room_lines, room_size, tag_of
from tools.task_index import read_title

WORLD = ""
DRAFT_NAME = re.compile(r"[A-Za-z0-9_-]+")
MOVE_FIELDS = ("x", "y", "storey", "w", "h")
EDITOR_AUTHOR = " (FEAT.562 layout editor)"
DISPLAY_MODES = {"group", "hidden", "instance", "legendhome", "miniature", "portal"}
DIRECTIONS = vocab.letters()
FRONT_SIDES = ("west", "north", "east", "south")
SIDE_OFFSETS = {"west": (-1, 0), "north": (0, 1), "east": (1, 0), "south": (0, -1)}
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
            if "room" in line:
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
    """(space id, name) of each space: the hand name, else the found layer's, else its display word. The editor reads only
    spaces[id].name of found.json, which its view carries whole; retired, held, maze and aloft are bake inputs it needs none of."""
    found = found_layer.load(root / found_layer.REL) if (root / found_layer.REL).is_file() else {}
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


def resolve_open(request, spaces, map_rooms, names):
    query = request.strip()
    folded = query.casefold()
    if folded == "world":
        return {"requested": request, "kind": "world", "name": "World"}
    if query in spaces:
        return {"requested": request, "kind": "space", "id": query}

    matches = [(space_id, name) for space_id, name in names.items() if name and name.casefold() == folded]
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
    raise ValueError(f"unknown space or area {query!r}. Use world, a space id, name, or box")


def in_box(box, x, y, storey):
    x1, y1, x2, y2, *levels = box
    return x1 <= x <= x2 and y1 <= y <= y2 and (not levels or levels[0] <= storey <= levels[1])


def selected_rooms(layout_rooms, opened, frame_id, map_rooms, realised_space=None):
    selected = {}
    realised_outside = False
    for room_id in sorted(layout_rooms, key=int):
        frame, space, centre, storey, size, realised = layout_rooms[room_id]
        if realised_space is not None and space != realised_space:
            continue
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


def layout_room_key(room_id, map_rooms):
    room = map_rooms.get(int(room_id)) if room_id else None
    return room.key if room is not None else ""


def space_attachment(record, map_rooms):
    front_room = layout_room_key(record.get("front_room"), map_rooms)
    front_into = layout_room_key(record.get("front_into"), map_rooms)
    if not front_room and not front_into:
        return None
    return {"front_room": front_room, "front_side": record.get("front_side", -1), "front_into": front_into,
            "inside_side": record.get("door", -1), "front_stair": record.get("front_stair", "")}


def entrance_position(outside, direction):
    _, _, centre, storey, size, _ = outside
    x, y = vector_pair(centre)
    width, height = vector_pair(size)
    dx, dy = SIDE_OFFSETS.get(direction, (0, 0))
    return x + dx * width / 2, y + dy * height / 2, storey


def selected_entrances(layout, opened, frame_id, rooms, map_rooms, names, realised_space):
    layout_rooms = layout["rooms"]
    selected_ids = {room["id"] for room in rooms.values()}
    restrict_to_rooms = realised_space is not None or opened["kind"] == "area"
    box = opened.get("box")

    def visible(source, outside_frame, at):
        return (outside_frame == frame_id and (not restrict_to_rooms or source in selected_ids)
                and (box is None or in_box(box, *at)))

    for space_id, record in layout["spaces"].items():
        if space_id == opened.get("id") or record.get("display") == "group":
            continue
        front = str(record.get("front_room") or "")
        side = record.get("front_side", -1)
        front_dir = FRONT_SIDES[side] if 0 <= side < len(FRONT_SIDES) else record.get("front_stair", "")
        name = names[space_id] or space_id.removeprefix("space:").replace("-", " ").capitalize()
        common = {"space": space_id, "name": name, "front_room": layout_room_key(front, map_rooms)}
        main_visible = False
        for key, look, centre, _, facing, storey in layout.get("portals", {}).get(space_id, ()):
            source, separator, direction = key.partition(" ")
            if not separator:
                source, direction = front, front_dir
            outside = layout_rooms.get(source)
            outside_frame = outside[0] if outside else record.get("parent", WORLD)
            at = entrance_position(outside, direction) if outside and outside[5] else (*vector_pair(centre), storey)
            if visible(source, outside_frame, at):
                x, y, storey = at
                yield {**common, "x": x, "y": y, "storey": storey, "facing": facing, "look": look}
                main_visible |= source == front and (not front_dir or direction == front_dir)
        if not main_visible and front in layout_rooms:
            outside = layout_rooms[front]
            at = entrance_position(outside, front_dir)
            if visible(front, outside[0], at):
                x, y, storey = at
                facing = record.get("front_fit", {}).get("facing", (side + 1) * 90 % 360)
                yield {**common, "x": x, "y": y, "storey": storey, "facing": facing, "look": "front"}


def footprints_overlap(first, second):
    x, y, w, h = first
    tx, ty, tw, th = second
    return min(x + w, tx + tw) - max(x, tx) > EPS and min(y + h, ty + th) - max(y, ty) > EPS


def exit_touches(drawn, room_id, target, direction):
    if drawn.frame(room_id) != drawn.frame(target):
        return False
    if direction not in "ud":
        return target in drawn.beside(room_id, direction)
    if drawn.cell(target)[2] - drawn.cell(room_id)[2] != (1 if direction == "u" else -1):
        return False
    return footprints_overlap(drawn.rect(room_id), drawn.rect(target))


def drawn_layout(rooms):
    cells = {room_id: (room["x"], room["y"], room["storey"]) for room_id, room in rooms.items()}
    rects = {room_id: (r["x"] - r["w"] / 2, r["y"] - r["h"] / 2, r["w"], r["h"]) for room_id, r in rooms.items()}
    return DrawnLayout(cells, rects, {key: room.get("frame", WORLD) for key, room in rooms.items()})


def room_ways(room, target_rooms):
    for way in room.exits:
        direction = DIRECTIONS.get(way.dir)
        if direction is not None and exit_rule.is_exit(way.flags):
            targets = exit_rule.targets(way.flags, (int(target) for target in way.to), target_rooms)
            yield direction, dict.fromkeys(targets)


def selected_exits(rooms, map_rooms, affected=None, *, drawn=None):
    if drawn is None:
        drawn = drawn_layout(rooms)
    for room_id, room in rooms.items():
        for direction, targets in room_ways(map_rooms[room_id], rooms):
            for target in targets:
                if target != room_id and (affected is None or room_id in affected or target in affected):
                    yield {"from": room["key"], "to": rooms[target]["key"], "dir": direction,
                           "ud": direction in "ud", "touching": exit_touches(drawn, room_id, target, direction)}


def overlap_groups(drawn):
    by_floor = defaultdict(list)
    for key in drawn.ids():
        by_floor[drawn.frame(key), drawn.cell(key)[2]].append(key)

    neighbors = defaultdict(set)
    for keys in by_floor.values():
        active = []
        for key in sorted(keys, key=lambda key: drawn.rect(key)[0]):
            rect = drawn.rect(key)
            west, _, width, _ = rect
            active = [(east, other) for east, other in active if east - west > EPS]
            for _, other_key in active:
                if footprints_overlap(rect, drawn.rect(other_key)):
                    neighbors[key].add(other_key)
                    neighbors[other_key].add(key)
            active.append((west + width, key))

    groups = []
    remaining = set(neighbors)
    while remaining:
        pending = [remaining.pop()]
        group = []
        while pending:
            key = pending.pop()
            group.append(key)
            unseen = neighbors[key] & remaining
            remaining.difference_update(unseen)
            pending.extend(unseen)
        groups.append(sorted(group))
    return sorted(groups)


def editor_map(map_path):
    seed = map_seed.read_cached(map_path if map_path is not None else paths.map_path())
    return seed.by_id(), seed.by_key()


def room_annotations(root, hand, selected, map_rooms, rooms_by_key):
    hand_ids = hand_rooms(root, hand, map_rooms, rooms_by_key)
    mapedits, titles = room_mapedits(root, selected, map_rooms, rooms_by_key)
    return {room_id: {"hand": room_id in hand_ids,
                      "mapedits": sorted(mapedits[room_id], key=lambda ticket: int(ticket.split(".")[1]))}
            for room_id in selected}, titles


def room_details(key, map_path=None, *, root=Path(paths.ROOT)):
    map_rooms, rooms_by_key = editor_map(map_path)
    room_id = room_reference(key, map_rooms, rooms_by_key)
    if room_id is None:
        raise FileNotFoundError(f"room {key!r} is missing from the map seed")
    room = map_rooms[room_id]
    hand = paths.read_json(root / HAND_PATH, missing_ok=True, default={})
    annotations, _ = room_annotations(root, hand, {room_id}, map_rooms, rooms_by_key)
    exits = []
    for direction, targets in room_ways(room, map_rooms):
        if targets:
            exits.extend({"dir": direction, "to": map_rooms[target].key, "to_name": map_rooms[target].first("name", "")}
                         for target in targets)
        else:
            exits.append({"dir": direction, "to": None, "to_name": ""})
    return {"key": room.key, **{field: room.first(field, "") for field in ("name", "description", "terrain", "area")},
            "exits": exits, **annotations[room_id]}


def export_layout(layout_path, request, map_path=None, *, root=Path(paths.ROOT)):
    layout = paths.read_json(layout_path)
    map_rooms, rooms_by_key = editor_map(map_path)
    hand = paths.read_json(root / HAND_PATH, missing_ok=True, default={})
    names = dict(space_names(layout["spaces"], hand, root))
    opened = resolve_open(request, layout["spaces"], map_rooms, names)
    is_space = opened["kind"] == "space"
    frame_id = opened["id"] if is_space else WORLD
    record = layout["spaces"].get(frame_id, {})
    inside = layout["rooms"].get(str(record.get("front_into", "")))
    realised_space = None
    if inside and inside[5] and inside[1] == frame_id and inside[0] != frame_id:
        realised_space, frame_id = frame_id, inside[0]
    rooms = selected_rooms(layout["rooms"], opened, frame_id, map_rooms, realised_space)
    mapedit_titles = {}
    if rooms:
        annotations, mapedit_titles = room_annotations(root, hand, rooms, map_rooms, rooms_by_key)
        for room_id, room in rooms.items():
            room.update(annotations[room_id])
    entrances = list(selected_entrances(layout, opened, frame_id, rooms, map_rooms, names, realised_space))
    result = {"open": opened, "frame": {"id": frame_id, "kind": "space" if frame_id else "world", "grid": 1.0},
              "rooms": list(rooms.values()), "exits": list(selected_exits(rooms, map_rooms)),
              "storeys": sorted({r["storey"] for r in rooms.values()} | {entry["storey"] for entry in entrances}),
              "mapedit_titles": mapedit_titles, "entrances": entrances}
    if is_space:
        result["attach"] = space_attachment(record, map_rooms)
    if realised_space is not None:
        result["read_only"] = True
    return result


def text_field(document, field):
    value = document.get(field)
    if not isinstance(value, str):
        raise ValueError(f"{field} must be a string")
    return value


def read_moves(document):
    moves = document.get("moves")
    if not isinstance(moves, list):
        raise ValueError("moves must be a list")
    by_key = {}
    for move in moves:
        if not isinstance(move, dict):
            raise ValueError("each move must be an object")
        key = text_field(move, "key")
        if not key or key in by_key:
            raise ValueError("move keys must be nonempty and unique")
        fields = {}
        for field in MOVE_FIELDS:
            value = move.get(field)
            if type(value) not in (int, float) or not math.isfinite(value):
                raise ValueError(f"move {key!r} needs a finite {field}")
            fields[field] = value
        if fields["storey"] % 1 or fields["w"] <= 0 or fields["h"] <= 0:
            raise ValueError(f"move {key!r} needs an integer storey and positive dimensions")
        by_key[key] = fields
    return by_key


def draft_frame(draft):
    frame = draft.get("frame")
    if not isinstance(frame, dict):
        raise ValueError("frame must be an object")
    frame_id = text_field(frame, "id")
    if frame_id.strip() != frame_id or frame.get("kind") != ("space" if frame_id else "world"):
        raise ValueError("draft frame must name the world or a space")
    return frame_id


def moved_ids(moves, seed):
    by_key = seed.by_key()
    by_id = seed.by_id()
    ids = {}
    for key in moves:
        room_id = room_reference(key, by_id, by_key)
        if room_id is None:
            raise ValueError(f"room {key!r} is missing from the map seed")
        if room_id in ids:
            raise ValueError(f"room {key!r} appears more than once in the draft")
        ids[room_id] = key
    return ids


def hand_sources(root, ids, seed):
    by_id, by_key = seed.by_id(), seed.by_key()
    by_name = {}
    by_room = defaultdict(set)
    folder = root / "tools/place_by_hand"
    for path in sorted(folder.glob("*.json")):
        spec = paths.read_json(path)
        if not isinstance(spec.get("rooms"), list) or not isinstance(spec.get("name"), str):
            continue
        source = path.relative_to(root).as_posix()
        by_name[spec["name"]] = source
        for line in spec["rooms"]:
            room_id = room_reference(line.get("room", ""), by_id, by_key)
            if room_id in ids and ("at" in line or "size" in line):
                by_room[room_id].add(source)
    return by_name, by_room


def previous_lines(held, fields, sources, fallback, spec):
    taken = {}
    files = set()
    tag = tag_of(spec)
    for field in fields:
        line = held.get(field)
        if not isinstance(line, dict):
            continue
        evidence = str(line.get("evidence", ""))
        if evidence.endswith(tag):
            continue
        taken[field] = line
        owner = OWNER.search(evidence)
        files.add(sources.get(owner.group(1), fallback) if owner else fallback)
    return taken, sorted(files)


def ensure_editor_output(path, owned):
    if path.is_symlink():
        raise PermissionError(f"refusing to overwrite {path}")
    if path.exists():
        try:
            existing = paths.read_json(path)
        except (ValueError, OSError):
            existing = None
        if not isinstance(existing, dict) or not owned(existing):
            raise PermissionError(f"refusing to overwrite {path}")
        return True
    return False


def write_draft_outputs(out, spec, preview_path, preview, name):
    replace_spec = ensure_editor_output(
        out, lambda data: data.get("name") == spec["name"] and str(data.get("who", "")).endswith(EDITOR_AUTHOR))
    replace_preview = ensure_editor_output(preview_path, lambda data: data.get("_layout_editor_draft") == name)
    out.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=out.parent, prefix=".layout-export-") as directory:
        staged_spec = Path(directory) / "spec"
        staged_preview = Path(directory) / "preview"
        staged_spec.write_text(overlay_layer.text(spec), encoding="utf-8")
        staged_preview.write_text(overlay_layer.text(preview), encoding="utf-8")
        previous_preview = Path(directory) / "previous"
        if replace_preview:
            previous_preview.hardlink_to(preview_path)
            staged_preview.replace(preview_path)
        else:
            preview_path.hardlink_to(staged_preview)
        try:
            if replace_spec:
                staged_spec.replace(out)
            else:
                out.hardlink_to(staged_spec)
        except OSError:
            if replace_preview:
                previous_preview.replace(preview_path)
            else:
                preview_path.unlink()
            raise


def export_draft(draft_path, out, map_path=None, *, root=Path(paths.ROOT), layout_path=None):
    draft = paths.read_json(draft_path)
    name = text_field(draft, "name")
    if not DRAFT_NAME.fullmatch(name):
        raise ValueError("draft names may contain only letters, digits, dashes and underscores")
    frame = draft_frame(draft)
    moves = read_moves(draft)
    if not moves:
        raise ValueError("the draft has no moves")
    note, words = text_field(draft, "note"), text_field(draft, "words")
    seed = map_seed.read_cached(map_path or paths.map_path())
    map_rooms = seed.by_id()
    ids = moved_ids(moves, seed)
    layout = paths.read_json(layout_path)["rooms"] if layout_path is not None else None
    sized_rooms = set(draft.get("sized_rooms", ()))
    hand = paths.read_json(root / HAND_PATH, missing_ok=True, default={}).get("rooms", {})
    sources, archived = hand_sources(root, ids, seed)
    who = f"the user, {datetime.now(timezone.utc).date()}{EDITOR_AUTHOR}"
    spec = {"name": f"layout_editor_{name}", "who": who, "rooms": [], "spaces": {}}
    tag = tag_of(spec)
    preview = overlay_layer.layer(None, schema=4, _layout_editor_draft=name)
    previous = {}
    for room_id, key in ids.items():
        room = map_rooms[room_id]
        move = moves[key]
        at = [move["x"], move["y"], int(move["storey"])]
        if abs(at[0]) > 100000 or abs(at[1]) > 100000 or abs(at[2]) > 64:
            raise ValueError(f"room {key!r} lies outside the overlay's coordinate range")
        size = [move["w"], move["h"]]
        if not all(0.25 <= side <= 6 for side in size):
            raise ValueError(f"room {key!r} needs a size from 0.25 to 6 cells on each axis")
        row = layout.get(str(room_id)) if layout is not None else None
        if layout is not None and (row is None or row[0] != frame or row[5]):
            raise ValueError(f"room {key!r} is missing from its draft frame or drawn in another space's frame")
        position = "local" if frame else "position"
        held = hand.get(room.key, {})
        held_size = held.get("size", {})
        size_frame = held.get("local", {}).get("space") if held_size.get("in") == "local" else WORLD
        previously_sized = vector_pair(row[4]) != (1, 1) if row is not None else key in sized_rooms
        reset_size = previously_sized or (size_frame == frame and held_size.get("cells", [1, 1]) != [1, 1])
        sized = size != [1, 1] or reset_size
        fields = [position, "size"] if sized else [position]
        taken, files = previous_lines(held, fields, sources, HAND_PATH.as_posix(), spec)
        replacing_own = any(str(held.get(field, {}).get("evidence", "")).endswith(tag) for field in fields)
        if not files and not replacing_own:
            files = sorted(archived[room_id] - {sources.get(spec["name"])})
        evidence = f"FEAT.562 layout editor draft {name}\n{note}\n{words}\nUndo: drop this line"
        if files:
            previous[room.key] = files
            evidence += "\nPrevious hand lines in " + ", ".join(files)
        line = {"room": f"map:{room_id}", "frame": frame, "at": at, "evidence": evidence}
        if taken:
            line["supersedes"] = taken
        for flag in ("over", "afloat"):
            if held.get(position, {}).get(flag):
                line[flag] = True
        entry = preview["rooms"][room.key] = {}
        room_lines(entry, line, frame, at, None, evidence)
        if sized:
            line["size"] = size
            room_size(entry, size, frame, evidence)
        spec["rooms"].append(line)

    out = Path(out)
    preview_path = out.with_suffix(".overlay.json")
    write_draft_outputs(out, spec, preview_path, preview, name)
    return {"path": str(out), "overlay": str(preview_path), "lines": spec["rooms"], "previous": previous}


def dump_placements(layout, ids, map_rooms):
    rows = layout["rooms"]
    frames = {rows[str(room_id)][0] for room_id in ids if str(room_id) in rows}
    rooms = {}
    for key, (frame, _space, centre, storey, size, _realised) in rows.items():
        if frame not in frames:
            continue
        room_id = int(key)
        x, y = vector_pair(centre)
        w, h = vector_pair(size)
        rooms[room_id] = {"key": map_rooms[room_id].key, "frame": frame, "x": x, "y": y, "storey": storey, "w": w, "h": h}
    return rooms


def draft_baseline(layout, moves, seed):
    ids = moved_ids(moves, seed)
    map_rooms = seed.by_id()
    rooms = dump_placements(layout, ids, map_rooms)
    return {
        "touching_exits": [way for way in selected_exits(rooms, map_rooms, ids) if way["touching"]],
        "sized_rooms": [key for room_id, key in ids.items() if room_id in rooms and (rooms[room_id]["w"], rooms[room_id]["h"]) != (1, 1)],
    }


def check_after(draft_path, after_path, map_path=None, *, before_path=None):
    draft = paths.read_json(draft_path)
    frame = draft_frame(draft)
    moves = read_moves(draft)
    seed = map_seed.read_cached(map_path or paths.map_path())
    ids = moved_ids(moves, seed)
    map_rooms = seed.by_id()
    rooms = dump_placements(paths.read_json(after_path), ids, map_rooms)
    placements = []
    for room_id, key in ids.items():
        asked = {"frame": frame, **moves[key]}
        actual = rooms.get(room_id)
        difference = {}
        if actual is None:
            difference["room"] = "missing from the after dump"
        else:
            actual = {field: actual[field] for field in asked}
            if actual["frame"] != frame:
                difference["frame"] = actual["frame"]
            else:
                for field in MOVE_FIELDS:
                    delta = actual[field] - asked[field]
                    if abs(delta) > EPS:
                        difference[field] = delta
        placements.append({"room": key, "asked": asked, "actual": actual, "difference": difference, "equal": not difference})

    drawn = drawn_layout(rooms)
    overlaps = [[rooms[room_id]["key"] for room_id in group] for group in overlap_groups(drawn)
                if ids.keys() & set(group)]
    ways = list(selected_exits(rooms, map_rooms, ids, drawn=drawn))
    baseline = draft_baseline(paths.read_json(before_path), moves, seed) if before_path is not None else draft
    before = baseline.get("touching_exits")
    report = {"placements": placements, "overlaps": overlaps, "broken": []}
    if before is None:
        report["non_touching"] = [way for way in ways if not way["touching"]]
        report["baseline_available"] = False
    else:
        touching = {(way["from"], way["to"], way["dir"]) for way in ways if way["touching"]}
        report["broken"] = [{**way, "touching": False} for way in before if (way["from"], way["to"], way["dir"]) not in touching]
        report["baseline_available"] = True
    return report


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    if argv and argv[0] in ("export-draft", "check-after"):
        command = argv[0]
        parser = argparse.ArgumentParser(prog=f"{Path(__file__).name} {command}")
        parser.add_argument("draft", type=Path)
        parser.add_argument("--map", dest="map_path")
        if command == "export-draft":
            parser.add_argument("--out", type=Path, required=True)
            parser.add_argument("--layout", type=Path)
        else:
            parser.add_argument("after", type=Path)
            parser.add_argument("--before", type=Path)
        args = parser.parse_args(argv[1:])
        try:
            if command == "export-draft":
                result = export_draft(args.draft, args.out, args.map_path, layout_path=args.layout)
            else:
                result = check_after(args.draft, args.after, args.map_path, before_path=args.before)
            print(json.dumps(result, ensure_ascii=False, indent=2))
            return int(command == "check-after" and any(not row["equal"] for row in result["placements"]))
        except (OSError, ValueError, KeyError, TypeError, OverflowError) as error:
            parser.exit(1, f"{parser.prog}: {error}\n")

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
    sys.exit(main())

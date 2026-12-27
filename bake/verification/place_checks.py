"""The release's checks of the places built from parts, read from the baked world and never from the plan that made it: every gem of the hand's
layer is laid and drawn (no old drawing in its stead), a river led through a place is wet and cut from its first water to its last at its own
levels, a ring of wall is whole and leaves its openings clear, a hand slope lies between its two floors, and a standing house has its model's
plan, one door size, its stated floor and a dry way down, and a way under a roof takes the floor that is laid.

Each *_faults() is pure and names what is wrong; verify_places() (the land) and verify_standing_houses() (the pieces) read the files and report (data/count_bands.json, rules at 0)."""
from __future__ import annotations

import gzip
import json
import os

import numpy as np

from bake.inputs.curtain_spec import WALL_KITS
from bake.layout_py import map_layout
from bake.room_rules.room_facts.presentation import LAID_STONE
from bake.room_rules.room_facts.sky import OPEN
from bake.shared.grid import CELL_UNITS, FINE
from bake.side_plan import side_record
from bake.sockets import curtain_walls, waterway
from bake.ways import room_clear, way_records

LEVEL_OFF = 0.05
GAP_MOST = 0.35
OVERLAP_MOST = 0.1
FLOOR_UNDER = 0.5
SIZE_OFF = 0.05
PLOT_SHARE = 0.5
FACE_LETTERS = (side_record.CLIFF_LETTER, side_record.OPEN_FROM_CLOSED)


def undrawn_gems(rows, wanted):
    """[(gem id, why)] of the hand's gems `wanted` that `rows` (surface.json `sockets` list and floor) do not lay and draw."""
    by_id = {str(r.get("id")): r for r in rows}
    out = []
    for gem in wanted:
        row = by_id.get(str(gem))
        if row is None:
            out.append((gem, "no bed in the baked world"))
        elif not row.get("laid") or not row.get("drawn"):
            out.append((gem, row.get("reason") or "; ".join(str(f.get("detail") or f.get("rule")) for f in row.get("fails") or ()) or "not drawn"))
    return out


def undrawn_line(faults, count):
    return "every place built from parts is drawn as built: %d of %d not%s" % (len(faults), count, "".join("; %s: %s" % fault for fault in faults))


def channel_faults(rows, fine, water, box, per=FINE):
    """[(gem id, why)] of the drawn waterways: a point of the channel with no water, with water of another level, or not cut to its bed.
    `water`: the water's level on every fine point, NaN where it is dry."""
    out = []
    for row in rows:
        if not row.get("waterway") or not row.get("drawn"):
            continue
        if "levels" not in row["waterway"]:
            out.append((row["id"], "no water level on the channel"))
            continue
        course = {"centre": row["centre"], **row["waterway"]}
        win = waterway.bounds(course, fine.shape, box["west"], box["north"], per)
        mask, level = waterway.window(course, win, box["west"], box["north"], per)
        part = (slice(win[0], win[1]), slice(win[2], win[3]))
        got, bed = np.asarray(water[part], float)[mask], np.asarray(fine[part], float)[mask]
        level = level[mask]
        dry = np.isnan(got)
        for why, bad in (("dry", dry), ("at another level", ~dry & (np.abs(got - level) > LEVEL_OFF)), ("not cut", bed > level - waterway.BED_DEPTH + LEVEL_OFF)):
            if bad.any():
                out.append((row["id"], "%d of %d channel points %s" % (int(bad.sum()), len(level), why)))
    return out


def _box(part, record, wide=None):
    scale = float(part.get("scale", 1.0))
    w = float(wide if wide is not None else record["width"]) * scale / 2.0
    d = float(record.get("depth", record["width"])) * scale / 2.0
    if round(float(part.get("turn", 0.0)) / 90.0) % 2:
        w, d = d, w
    x, y = part["at"]
    return (x - w, x + w, y - d, y + d)


def _overlap(a, b):
    return min(min(a[1], b[1]) - max(a[0], b[0]), min(a[3], b[3]) - max(a[2], b[2]))


def ring_faults(row, spec, records):
    """[why] of the baked ring of `row` (its parts and its waterway's openings) round the hand's `spec` (the row's `curtain`): a stretch of the
    outline nothing closes, a wall module in an opening, a wall module off the outline."""
    kit, ring = WALL_KITS[spec["kit"]], spec["ring"]
    _k, _length, thick = curtain_walls.wall_size(spec, records)
    modules = {kit["wall"], *kit.get("ruined", ())}
    walls, closing, openings = [], [(b[0], b[2], b[1], b[3]) for b in ring.get("closed", ())], []
    for part in row.get("parts") or ():
        record = records.get(part["piece"])
        if record is None:
            continue
        if part["piece"] in modules:
            walls.append(_box(part, record))
        elif record.get("wall_width"):
            body = _box(part, record, record["wall_width"])
            openings.append((part["piece"], body))
            closing.append(body)
        elif part["piece"] == kit["tower"]:
            closing.append(_box(part, record))
    for opening in (row.get("waterway") or {}).get("openings") or ():
        built = opening.get("wall")
        if not built:
            continue
        (x, y), deep = built["at"], built["depth"] / 2.0
        lies = opening["side"] in ("north", "south")
        for half, into in ((built["frame"], closing), (built["half"], openings)):
            shape = (x - half, x + half, y - deep, y + deep) if lies else (x - deep, x + deep, y - half, y + half)
            into.append(shape if into is closing else ("the river's opening", shape))
    out = []
    bands = []
    for side, line, lo, hi, _start, _end in curtain_walls.ring_edges(ring["outline"]):
        sign = 1 if side in ("north", "east") else -1
        near, far = sorted((sign * line, sign * (line - thick)))
        lies = side in ("north", "south")
        band = (lo, hi, near, far) if lies else (near, far, lo, hi)
        bands.append((min(band[0], band[0] - thick), band[1] + thick, band[2], band[3]) if lies else (band[0], band[1], band[2] - thick, band[3] + thick))
        def corner(end, near=near, far=far, lies=lies):
            cell = (end, end, near, far) if lies else (near, far, end, end)
            return (cell[0] - thick, cell[1] + thick, cell[2], cell[3]) if lies else (cell[0], cell[1], cell[2] - thick, cell[3] + thick)
        met = [s for s in walls + closing if _overlap(s, band) > 0.0]
        at = lo + thick if any(_overlap(s, corner(lo)) > 0.0 for s in met) else lo
        end = hi - thick if any(_overlap(s, corner(hi)) > 0.0 for s in met) else hi
        for a, b in sorted((s[0], s[1]) if lies else (s[2], s[3]) for s in met):
            if min(a, end) - at > GAP_MOST:
                out.append("%s wall open from %.1f to %.1f" % (side, at, min(a, end)))
            at = max(at, b)
        if end - at > GAP_MOST:
            out.append("%s wall open from %.1f to %.1f" % (side, at, end))
    for box in walls:
        middle = ((box[0] + box[1]) / 2.0, (box[2] + box[3]) / 2.0)
        where = "(%.1f, %.1f)" % middle
        if not any(b[0] - OVERLAP_MOST <= middle[0] <= b[1] + OVERLAP_MOST and b[2] - OVERLAP_MOST <= middle[1] <= b[3] + OVERLAP_MOST for b in bands):
            out.append("a wall module at %s stands off the ring" % where)
        out.extend("a wall module at %s stands in %s" % (where, name) for name, shape in openings if _overlap(box, shape) > OVERLAP_MOST)
    return out


def past_faces(span, ends, rows):
    """`span` (first, past the last fine line) of a strip along two rooms' shared side, one line shorter at each of its `ends` (their side letters) where a
    room of `rows` has a cliff or a steep side; `span` itself where nothing would be left to judge."""
    first, last = (any(side_record.letter(row, end) in FACE_LETTERS for row in rows) for end in ends)
    cut = span[0] + first, span[1] - last
    return cut if cut[0] < cut[1] else span


def slope_faults(lines, rooms, plates, fine):
    """[(line, why)] of the hand's `slope` sides (side_hand.slopes()) between two dry rooms: the land between their stand areas falls
    FLOOR_UNDER or more under the lower floor. Where a cliff or a steep side of either room meets an end of the strip, its last line of points is
    that side's edge and no part of the slope. `rooms`: heights.json's rows, `plates`: surface.json's."""
    from bake.planes.planes_faces import shared_side
    rects = {k: (p["middle"][0] - p["part"][0] / CELL_UNITS / 2.0, p["middle"][1] - p["part"][1] / CELL_UNITS / 2.0, p["part"][0] / CELL_UNITS,
                 p["part"][1] / CELL_UNITS) for k, p in plates.items() if p.get("middle") and p.get("part") and "water" not in p}
    out = []
    for rid, sides in sorted(lines.items()):
        here = rooms.get(rid) or {}
        if rid not in rects or len(here.get("core") or ()) != 4:
            continue
        for other in sorted(k for k in rects if k != rid and abs(rects[k][0] - rects[rid][0]) <= 2.0 and abs(rects[k][1] - rects[rid][1]) <= 2.0):
            there, shared = rooms.get(other) or {}, shared_side(rects[rid], rects[other])
            if shared is None or shared[0] not in sides or len(there.get("core") or ()) != 4:
                continue
            (a0, a1, a2, a3), (b0, b1, b2, b3) = here["core"], there["core"]
            columns, lines_ = (max(a0, b0), min(a1, b1)), (max(a2, b2), min(a3, b3))
            if shared[0] in "ns":
                lines_ = (min(a3, b3), max(a2, b2))
                columns = past_faces(columns, "we", (here, there))
            else:
                columns = (min(a1, b1), max(a0, b0))
                lines_ = past_faces(lines_, "ns", (here, there))
            between = fine[lines_[0]:lines_[1], columns[0]:columns[1]]
            low = min(float(here["floor"]), float(there["floor"]))
            if between.size and float(between.min()) < low - FLOOR_UNDER:
                out.append((sides[shared[0]], "%s to %s: the land falls to %.2f under the lower floor %.2f" % (rid, other, float(between.min()), low)))
    return out


def _declared_house_groups(rooms):
    groups = {}
    for rid, room in sorted((rooms or {}).items()):
        group = str(((room or {}).get("look") or {}).get("house_group") or "").strip()
        if group:
            groups.setdefault(group, set()).add(str(rid))
    return groups


def _member_rects(members, frames, plates):
    in_frames = {}
    for r in members:
        found = [fname for fname, frame in (frames or {}).items() if r in (frame.get("rooms") or {})]
        if len(found) > 1:
            return None, "room %s appears in multiple frames %s" % (r, sorted(found))
        if found:
            in_frames[r] = found[0]
    if in_frames:
        if len(in_frames) != len(members) or len(set(in_frames.values())) != 1:
            return None, "multi-room house rooms %s span multiple frames" % ", ".join(members)
        rows = frames[next(iter(in_frames.values()))]["rooms"]
        storeys = {rows[r][4] for r in members}
        if len(storeys) != 1:
            return None, "multi-room house spans multiple storeys %s" % sorted(storeys)
        return [(rows[r][0] * CELL_UNITS, rows[r][1] * CELL_UNITS,
                 (rows[r][0] + rows[r][2]) * CELL_UNITS, (rows[r][1] + rows[r][3]) * CELL_UNITS) for r in members], None
    rects, floors = [], []
    for r in members:
        plate = (plates or {}).get(r) or {}
        middle, part, floor = plate.get("middle"), plate.get("part"), plate.get("f")
        if not middle or len(middle) != 2 or not part or len(part) != 2 or part[0] <= 0.0 or part[1] <= 0.0 or floor is None:
            return None, "multi-room house room %s has no world plate geometry" % r
        mx, my = float(middle[0]) * CELL_UNITS, float(middle[1]) * CELL_UNITS
        pw, ph = float(part[0]), float(part[1])
        rects.append((mx - pw / 2.0, my - ph / 2.0, mx + pw / 2.0, my + ph / 2.0))
        floors.append(float(floor))
    if max(floors) - min(floors) > LEVEL_OFF:
        return None, "multi-room house spans multiple floors %s" % sorted(floors)
    return rects, None


def _single_room_plan(rid, frames, plates):
    found = [fname for fname, frame in (frames or {}).items() if rid in (frame.get("rooms") or {})]
    if len(found) > 1:
        return None, "room %s appears in multiple frames %s" % (rid, sorted(found))
    if found:
        row = frames[found[0]]["rooms"][rid]
        if len(row) >= 4 and row[2] > 0.0 and row[3] > 0.0:
            return [float(row[2]) * CELL_UNITS, float(row[3]) * CELL_UNITS], None
    plate = (plates or {}).get(rid) or {}
    return plate.get("part") or [0.0, 0.0], None


def _authored_cells_fault(anchor, rects, ux0, uy0, uw, ud, front_dir, cells):
    if not cells or any(not isinstance(c, (list, tuple)) or len(c) != 2 for c in cells):
        return (anchor, "model authored cells %s are invalid" % (cells,))
    grid = {(int(r), int(c)) for r, c in cells}
    rows = max(r for r, _ in grid) + 1
    cols = max(c for _, c in grid) + 1
    if min(r for r, _ in grid) < 0 or min(c for _, c in grid) < 0:
        return (anchor, "model authored cells %s are invalid" % (cells,))
    cw, ch = (uw / cols, ud / rows) if front_dir in ("north", "south") else (uw / rows, ud / cols)
    for r in range(rows):
        for c in range(cols):
            if front_dir == "south":
                bx0, by0 = ux0 + c * cw, uy0 + r * ch
            elif front_dir == "north":
                bx0, by0 = ux0 + (cols - 1 - c) * cw, uy0 + (rows - 1 - r) * ch
            elif front_dir == "east":
                bx0, by0 = ux0 + (rows - 1 - r) * cw, uy0 + c * ch
            else:
                bx0, by0 = ux0 + r * cw, uy0 + (cols - 1 - c) * ch
            bx1, by1 = bx0 + cw, by0 + ch
            covered = sum(max(0.0, min(rect[2], bx1) - max(rect[0], bx0)) * max(0.0, min(rect[3], by1) - max(rect[1], by0)) for rect in rects)
            if (r, c) in grid:
                if abs(covered - cw * ch) > 1e-2:
                    return (anchor, "multi-room house authored cell (%d, %d) is uncovered (covered %.2f of %.2f)" % (r, c, covered, cw * ch))
            elif covered > 1e-2:
                return (anchor, "multi-room house intrudes into cut-out cell (%d, %d) (covered %.4f)" % (r, c, covered))
    return None


def multi_room_house_faults(house_records, frames, ways, plates=None, rooms=None):
    from bake.room_rules import model_doors
    groups = _declared_house_groups(rooms)
    if not groups:
        return [], set()
    out, grouped_rooms = [], set()
    ways_by_room = {}
    for key, way in sorted((ways or {}).items()):
        for r in set(key.replace("|", ":").split(":")):
            ways_by_room.setdefault(r, []).append((key, way))
    for group_name, expected in sorted(groups.items()):
        anchor = sorted(expected)[0]
        if len(expected) < 2:
            out.append((anchor, "house_group %s declares fewer than two rooms" % group_name))
            continue
        matching = [h for h in (house_records or ()) if set(map(str, h.get("rooms") or ())) & expected]
        if len(matching) != 1:
            out.append((anchor, "house_group %s matched %d house records, expected 1" % (group_name, len(matching))))
            continue
        house = matching[0]
        members = [str(r) for r in (house.get("rooms") or ())]
        if len(set(members)) != len(members):
            out.append((anchor, "duplicate room in house_group %s" % group_name))
            continue
        if set(members) != expected:
            out.append((anchor, "house_group %s has rooms %s, expected %s" % (group_name, sorted(members), sorted(expected))))
            continue
        file = str(house.get("model") or "")
        info = model_doors.standing_house(file)
        if not info:
            out.append((anchor, "house_group %s model %s is not a standing house" % (group_name, file or "none")))
            continue
        mismatched = [r for r in sorted(expected) if str(((rooms or {}).get(r) or {}).get("house_model") or "") != file]
        if mismatched:
            out.append((mismatched[0], "house_group %s room %s model disagrees with %s" % (group_name, mismatched[0], file)))
            continue
        grouped_rooms.update(expected)
        rects, geom_err = _member_rects(members, frames, plates)
        if geom_err:
            out.append((anchor, geom_err))
            continue
        overlapped = False
        for i in range(len(rects)):
            for j in range(i + 1, len(rects)):
                ox = min(rects[i][2], rects[j][2]) - max(rects[i][0], rects[j][0])
                oy = min(rects[i][3], rects[j][3]) - max(rects[i][1], rects[j][1])
                if ox > 1e-3 and oy > 1e-3:
                    overlapped = True
                    out.append((anchor, "multi-room house rooms %s and %s overlap" % (members[i], members[j])))
                    break
            if overlapped:
                break
        if overlapped:
            continue
        ux0, uy0 = min(r[0] for r in rects), min(r[1] for r in rects)
        ux1, uy1 = max(r[2] for r in rects), max(r[3] for r in rects)
        uw, ud = ux1 - ux0, uy1 - uy0
        front = house.get("front") or {}
        front_room, front_dir, front_to = str(front.get("room", "")), str(front.get("dir", "")), str(front.get("to", ""))
        if front_room not in expected or front_dir not in model_doors.SIDES or not front_to or front_to in expected:
            out.append((anchor, "multi-room house has invalid outside front %s" % front))
            continue
        if info.get("cells"):
            cell_fault = _authored_cells_fault(anchor, rects, ux0, uy0, uw, ud, front_dir, info["cells"])
            if cell_fault:
                out.append(cell_fault)
                continue
        else:
            sum_area = sum((r[2] - r[0]) * (r[3] - r[1]) for r in rects)
            if abs(sum_area - uw * ud) > 1e-2:
                out.append((anchor, "multi-room house union %.2f by %.2f has gaps (sum area %.2f)" % (uw, ud, sum_area)))
                continue
        rect_by_room = dict(zip(members, rects, strict=True))
        fr = rect_by_room[front_room]
        edge_delta = {"west": abs(fr[0] - ux0), "south": abs(fr[1] - uy0), "east": abs(fr[2] - ux1), "north": abs(fr[3] - uy1)}[front_dir]
        if edge_delta > SIZE_OFF:
            out.append((front_room, "front %s:%s does not lie on an outer edge of the house union" % (front_room, front_dir)))
            continue
        size = info["size"]
        facing_ns = front_dir in ("north", "south")
        across, deep = (uw, ud) if facing_ns else (ud, uw)
        in_frames_any = any(r in (frame.get("rooms") or {}) for frame in (frames or {}).values() for r in members)
        miniature = (not in_frames_any) and all(((plates or {}).get(r) or {}).get("kind") == "built" for r in members)
        scale = 1.0
        if miniature:
            scales = [across / size[0], deep / size[2]]
            if min(scales) <= 0.0 or max(scales) > 1.0 + 1e-3 or abs(scales[0] - scales[1]) > 1e-3:
                out.append((anchor, "multi-room miniature union %.2f by %.2f is not a uniform scale of %.2f by %.2f" % (across, deep, size[0], size[2])))
                continue
            scale = sum(scales) / 2.0
        if abs(across - size[0] * scale) > SIZE_OFF or abs(deep - size[2] * scale) > SIZE_OFF:
            out.append((anchor, "multi-room union %.2f by %.2f does not match model %.2f by %.2f at full scale" % (across, deep, size[0], size[2])))
            continue
        doorways = set(model_doors.doorways(file))
        outward_ways = {}
        internal_adj = {r: set() for r in members}
        seen_ways = set()
        for r in members:
            for key, way in ways_by_room.get(r, ()):
                if key in seen_ways:
                    continue
                seen_ways.add(key)
                faces = [f for f in (way.get("faces") or {}).values() if f]
                rooms_in_way = {str(f.get("room", "")) for f in faces}
                if rooms_in_way and rooms_in_way <= expected:
                    for a in rooms_in_way:
                        for b in rooms_in_way:
                            if a != b:
                                internal_adj[a].add(b)
                    if str(way.get("drawer") or "").startswith("model:"):
                        out.append((r, "%s: internal way drawn by exterior model %s" % (key, way.get("drawer"))))
                    for f in faces:
                        model = f.get("model")
                        if isinstance(model, dict) and model and (model.get("file") != file or model.get("face") != "inside" or bool(model.get("leaf"))):
                            out.append((r, "%s: internal way has invalid model face %s" % (key, model)))
                else:
                    for f in faces:
                        rm = str(f.get("room", ""))
                        far = str(f.get("far", ""))
                        side = str(f.get("dir", ""))
                        if rm not in expected or far in expected or side not in model_doors.SIDES:
                            continue
                        f_out = next((o for o in faces if str(o.get("room", "")) == far and str(o.get("far", "")) == rm), None)
                        outward_ways[(rm, side, far)] = (key, way, f, f_out)
                        if model_doors.model_face(front_dir, side) not in doorways:
                            out.append((rm, "%s: outward way on %s not offered by %s" % (key, side, file)))
        visited = {members[0]}
        queue = [members[0]]
        while queue:
            cur = queue.pop(0)
            for nxt in internal_adj.get(cur, ()):
                if nxt not in visited:
                    visited.add(nxt)
                    queue.append(nxt)
        if visited != expected:
            out.append((anchor, "house_group %s rooms %s are not connected by internal ways" % (group_name, sorted(expected))))
        front_hit = outward_ways.get((front_room, front_dir, front_to))
        if front_hit is None:
            out.append((anchor, "front %s:%s->%s not present among outward ways %s" % (front_room, front_dir, front_to, sorted(outward_ways))))
        else:
            key, _way, f_in, f_out = front_hit
            out_model = (f_out or {}).get("model") if isinstance((f_out or {}).get("model"), dict) else {}
            in_model = (f_in or {}).get("model") if isinstance((f_in or {}).get("model"), dict) else {}
            has_front = out_model.get("file") == file and out_model.get("face") == "front"
            bad_in = bool(in_model) and (in_model.get("file") != file or in_model.get("face") not in ("front", "inside"))
            if not has_front or bad_in:
                out.append((front_room, "%s: exterior front face missing %s front model (out=%s in=%s)" % (key, file, out_model, in_model)))
        if len(outward_ways) > len(doorways):
            out.append((anchor, "multi-room house has %d outward fronts for %d doorways" % (len(outward_ways), len(doorways))))
    return out, grouped_rooms


def standing_house_faults(houses, plates, pads, ways, ends, rows, house_records=(), frames=None, rooms=None):
    """[(room, why)] of the houses with a doorway of their own (`houses` {room id: model file}): a way through it has another opening than its
    door, or, of a scene that stands at its own size (a kit house is fitted to its room), the room's rectangle is not the model's plan or the
    plan fills more than PLOT_SHARE of its cell; the land is levelled under it across a place's river (`pads`: surface.json `house_pads.list`), or a way down opens over that river (`rows`)."""
    from bake.room_rules import model_doors
    from bake.room_rules.side_records import kit_house
    out, grouped_rooms = multi_room_house_faults(house_records, frames, ways, plates=plates, rooms=rooms)
    rivers = [r for r in rows if r.get("waterway") and r.get("drawn")]
    pads_by_room = {}
    for pad in pads:
        if pad.get("laid"):
            for r in map(str, pad.get("rooms") or ()):
                pads_by_room.setdefault(r, []).append(pad)
    ways_by_room = {}
    for key, way in sorted(ways.items()):
        for r in set(key.replace("|", ":").split(":")):
            ways_by_room.setdefault(r, []).append((key, way))
    for rid, file in sorted(houses.items()):
        size, plate = model_doors.standing_house(file)["size"], plates.get(rid) or {}
        plan, frame_err = _single_room_plan(rid, frames, plates)
        own_size = not file.startswith(kit_house.FOLDER) and rid not in grouped_rooms
        if own_size and frame_err:
            out.append((rid, frame_err))
            continue
        if plan is None:
            plan = plate.get("part") or [0.0, 0.0]
        if own_size and max(abs(a - b) for a, b in zip(sorted(plan), sorted((size[0], size[2])), strict=True)) > SIZE_OFF:
            out.append((rid, "plan %s, model %s by %s" % (plan, size[0], size[2])))
        if own_size and plan[0] * plan[1] > PLOT_SHARE * CELL_UNITS * CELL_UNITS:
            out.append((rid, "its plan covers %d%% of its cell" % round(100.0 * plan[0] * plan[1] / CELL_UNITS / CELL_UNITS)))
        for pad in pads_by_room.get(rid, ()):
            out.extend((rid, "its levelled pad fills the river of %s" % r["id"]) for r in rivers if waterway.meets(
                {"centre": r["centre"], **r["waterway"]}, [c - h / CELL_UNITS for c, h in zip(pad["centre"], pad["half"], strict=True)] + [2.0 * h / CELL_UNITS for h in pad["half"]]))
        for key, way in ways_by_room.get(rid, ()):
            for face in (way.get("faces") or {}).values():
                model = (face or {}).get("model") or {}
                if model.get("file") != file:
                    continue
                door = model_doors.standing_opening(model)
                if not door:
                    continue
                for name, got in [("way", way.get("opening")), ("leaf", (way.get("leaf") or {}).get("opening")),
                                  *(("window", f["window"]) for f in way["faces"].values() if f and f.get("model") and f.get("window"))]:
                    if got and max(abs(got[k] - door[k]) for k in ("width", "height")) > SIZE_OFF:
                        out.append((rid, "%s: the %s is %.2f by %.2f, the door %.2f by %.2f" % (key, name, got["width"], got["height"], door["width"], door["height"])))
        down = (ends.get(rid) or {}).get("down")
        if down and plate.get("middle"):
            dims = [v / CELL_UNITS for v in plan]
            opening = room_clear.rect_in(plate["middle"], dims, map_layout.own_scale(dims), "down", down)
            out.extend((rid, "its way down opens over the river of %s" % r["id"]) for r in rivers
                       if waterway.meets({"centre": r["centre"], **r["waterway"]}, opening))
    return out


def painted_faults(plot, shut, walls, key):
    from bake.edges import plots as plot_table
    if not plot.painted:
        return ["every way out of it is hidden and it has no painted door"] if shut and walls else []
    if not shut:
        return ["it has a painted door, but not every way out of it is hidden"]
    if plot.painted not in walls:
        return ["its painted door on the %s faces no street or open room" % plot.painted[1]]
    chosen = plot_table.painted_side(key, plot, walls)
    return [] if plot.painted == chosen else ["its painted door is on the %s of room %s, its key chooses the %s of room %s" % (
        plot.painted[1], "%d.%d" % plot.painted[0], chosen[1], "%d.%d" % chosen[0])]


def plot_faults(plots, frames, sides, houses):
    """[(room, why)] of the houses that stand on their plot (edges.json.gz `plots`): their walls are the walls of their rooms, so the design's size,
    grid and ways are the rooms' own as shipped (`frames` the edge table's rows, `sides` the way rows), all on one floor, and no other house
    (`houses`) is drawn over a room of theirs."""
    from bake.edges import plots as plot_table
    from bake.edges import plots_beside
    out, owned = [], {room: "a model" for house in houses for room in house["rooms"]}
    sides_by_room = {}
    for idx, row in enumerate(sides):
        for room in {face["room"] for face in row["faces"].values()}:
            sides_by_room.setdefault(room, []).append(idx)
    legend_extra, legend_at = plot_table.legend_rows(frames), {}
    for made in plots:
        rooms = made["rooms"]
        home = plot_table.home_frame_of(frames, rooms)
        if not home or str(frames[home].get("entrance") or "") not in rooms:
            continue
        parent, row = plot_table.legend_cell(frames, home, rooms[0])
        legend_at[rooms[0]] = (home, parent)
        if row:
            legend_extra.setdefault(parent, {})[rooms[0]] = row
    for made in plots:
        rooms, plot = made["rooms"], plot_table.Plot.read(made["design"])
        for room in rooms:
            if room in owned:
                out.append((room, "%s stands over it beside its plot house" % owned[room]))
            owned[room] = "a second plot house"
        home, parent = legend_at.get(rooms[0], ("", ""))
        if home and parent:
            frame = parent
            rows = {**frames[parent]["rooms"], **legend_extra.get(parent, {})}
        elif home:
            frame, rows = "", None
        else:
            frame, rows = next(((name, frame["rooms"]) for name, frame in frames.items() if all(room in frame["rooms"] for room in rooms)), ("", None))
            rows = {**rows, **legend_extra.get(frame, {})} if rows is not None else None
        if rows is None:
            out.append((rooms[0], "its rooms lie in no one frame"))
            continue
        if len(rooms) != len(plot.cells):
            out.append((rooms[0], "its house has %d rooms, its design %d" % (len(rooms), len(plot.cells))))
            continue
        for room, cell in zip(rooms, plot.cells, strict=True):
            row, planned = rows[room], tuple(count * size for count, size in zip(plot.span(cell), plot.size, strict=True))
            if max(abs(row[axis + 2] - planned[axis]) for axis in (0, 1)) * CELL_UNITS > SIZE_OFF or abs(row[6] - 1.0) > LEVEL_OFF:
                out.append((room, "its rectangle is %.2f by %.2f at scale %.2f, its house's %.2f by %.2f" % (row[2], row[3], row[6], *planned)))
            if abs(row[5] - rows[rooms[0]][5]) > LEVEL_OFF:
                out.append((room, "its floor is %.2f, its house's %.2f" % (row[5], rows[rooms[0]][5])))
        try:
            cells = plot_table.cells_in(rows, rooms, plot.size)
        except plot_table.NoPlot as why:
            out.append((rooms[0], str(why)))
            continue
        if [cells[room] for room in rooms] != list(plot.cells):
            out.append((rooms[0], "its rooms lie at %s, its house's at %s" % ([cells[room] for room in rooms], list(plot.cells))))
            continue
        beside = [sides[idx] for idx in sorted({idx for room in rooms for idx in sides_by_room.get(room, ())})]
        if home:
            inside = set(frames[home].get("rooms", {})) - set(rooms)
            beside = [row for row in beside if not any(face["room"] in inside for face in row["faces"].values())]
        for hidden, doorways in ((False, plot.cells), (True, plot.hidden)):
            ways, word = plot_table.ways_of(beside, rooms, hidden), "hidden " if hidden else ""
            for room in rooms:
                seen, planned = ways.get(room, {}), doorways.get(cells[room], {})
                for side in sorted(seen.keys() | planned.keys()):
                    if side not in seen or side not in planned:
                        out.append((room, "its %s side has a %s" % (side, word + ("way its house walls up" if side in seen else "doorway and no way"))))
                    elif seen[side].word != planned[side].word:
                        out.append((room, "its %sway %s is %s, its house's doorway %s" % (word, side, seen[side].word, planned[side].word)))
        out.extend((rooms[0], why) for why in painted_faults(plot, plot_table.shut(beside, rooms),
                                                             plot_table.painted_walls(plot, [(cells[room], side) for room, side in plots_beside.open_walls(rows, rooms)]), made.get("key", "")))
    return out


def way_floor_faults(rooms, floors):
    left = {rid for ids in floors["left"].values() for rid in ids}
    out = []
    for rid, room in sorted(rooms.items()):
        if rid in left or room["look_sky"] == OPEN or not any(entry.get("road") for entry in (room.get("exits") or {}).values()):
            continue
        said, laid = str((room["look"].get("materials") or {}).get("floor", "")), floors["rooms"].get(rid, "")
        if said != laid and (said in LAID_STONE or laid in LAID_STONE):
            out.append((rid, "its way stands on %s, its floor is laid as %s" % (said or "no said floor", laid or "nothing")))
    return out


def water_levels(folder, shape):
    """The water's level on every fine point of the baked world, NaN where it is dry (water.bin, water.json)."""
    from bake.shared.world_io import read_runs, runs_labels
    labels = folder.labels() if hasattr(folder, "labels") else runs_labels(read_runs(folder), shape)
    reaches = _read(folder, "water.json")["reaches"]
    level = np.full(max([int(r["id"]) for r in reaches] + [0]) + 1, np.nan)
    for reach in reaches:
        level[int(reach["id"])] = reach["level"]
    return level[labels]


def _read(folder, name):
    if hasattr(folder, "json_of"):
        return folder.json_of(name)
    path = os.path.join(folder, name)
    if name.endswith(".gz"):
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            return json.load(handle)
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def verify_places(folder, fine, world, expect):
    from bake.inputs import hand_layers
    from bake.shared import hand_layer_files
    from bake.side_plan import side_hand
    from bake.sockets import gem_layout
    surface = _read(folder, "surface.json")
    sockets = surface.get("sockets") or {}
    rows = sockets.get("list") or []
    hand = hand_layers.gems()
    faults = undrawn_gems(rows + (sockets.get("floor") or []), [g["id"] for g in hand])
    expect(not faults, undrawn_line(faults, len(hand)), "gems_drawn", len(faults))
    faults = channel_faults(rows, fine, water_levels(folder, fine.shape), world["box"]) if any(r.get("waterway") for r in rows) else []
    expect(not faults, "a river through a place is wet and cut from end to end: %d faults %s" % (len(faults), faults[:4]), "gem_channels", len(faults))
    by_id, records = {r["id"]: r for r in rows}, gem_layout.pieces()
    faults = [(g["id"], why) for g in hand if (g.get("curtain") or {}).get("ring") and g["id"] in by_id for why in ring_faults(by_id[g["id"]], g["curtain"], records)]
    expect(not faults, "a place's ring of wall is whole, its openings clear: %d faults %s" % (len(faults), faults[:4]), "gem_rings", len(faults))
    lines = side_hand.slopes(side_hand.hand_sides(hand_layer_files.OVERLAYS))
    faults = slope_faults(lines, _read(folder, "heights.json")["rooms"], surface["plates"], fine)
    expect(not faults, "the hand's slopes lie between their two floors: %d not %s" % (len(faults), faults[:4]), "hand_slopes", len(faults))


def verify_standing_houses(folder, expect):
    from bake.room_rules import model_doors
    surface = _read(folder, "surface.json")
    rows = (surface.get("sockets") or {}).get("list") or []
    rooms = _read(folder, "rooms.json.gz")["rooms"]
    houses = {k: r["house_model"] for k, r in rooms.items() if model_doors.standing_house(r.get("house_model"))}
    ways = folder.ways() if hasattr(folder, "ways") else way_records.read(way_records.path_in(folder))
    table = _read(folder, "edges.json.gz")
    faults = plot_faults(table["plots"], table["frames"], list(ways["sides"]["rows"].values()), table["houses"]) + standing_house_faults(houses, surface["plates"], (surface.get("house_pads") or {}).get("list") or (), ways["sides"]["rows"], ways["ends"], rows, table["houses"], table["frames"], rooms)
    expect(not faults, "a standing house has its model's plan, door, floor and a dry way down: %d faults %s" % (len(faults), faults[:4]), "standing_houses", len(faults))
    faults = way_floor_faults(rooms, _read(folder, "room_floors.json"))
    expect(not faults, "a way under a roof takes the floor that is laid: %d faults %s" % (len(faults), faults[:4]), "way_floors", len(faults))

from __future__ import annotations

import math
import os

from bake.shared import grid, keys, vocab
from bake.side_pieces import frame_land as fl

MOORED_WATERFRONT_KINDS = ("dock", "pier", "jetty", "quay", "wharf", "landing")
GRID_SIZE = float(grid.CELL_UNITS)
HALF = GRID_SIZE * 0.5
MOORED_OUT = 3.1
WAY_HALF = 2.0
OFFSETS = ((-1, 0), (0, 1), (1, 0), (0, -1))


def _rect_tuple(rect):
    if isinstance(rect, (tuple, list)):
        return float(rect[0]), float(rect[1]), float(rect[2]), float(rect[3])
    return float(rect.position.x), float(rect.position.y), float(rect.size.x), float(rect.size.y)


def frame_land_moorings(land, per, rect, room_floor, free_sides, length=3.0, footprint=0.5):
    rx, ry, rw, rh = _rect_tuple(rect)
    lx0, ly0 = rx + rw * 0.5 + 0.5, ry + rh * 0.5 + 0.5
    near = WAY_HALF + length * 0.5 + 0.2
    far = max(near, HALF - length * 0.5 - 0.2)
    d_samples = (MOORED_OUT - footprint, MOORED_OUT, MOORED_OUT + footprint)
    a_samples = (near - length * 0.5, near, (near + far) * 0.5, far, far + length * 0.5)
    bodies = {int(b["id"]): b for b in land.bodies}
    h_rows, w_cols = land.water.shape
    out = []
    for side in free_sides:
        ox, oy = OFFSETS[side]
        ax, ay = oy, -ox
        half_out = (rw * 0.5) if ox != 0 else (rh * 0.5)
        wet_signs = []
        body_level = None
        for dir_sign in (1, -1):
            bid = 0
            ok = True
            for d in d_samples:
                for a in a_samples:
                    lx = lx0 + ox * (half_out + d / GRID_SIZE) + ax * (a * dir_sign / GRID_SIZE)
                    ly = ly0 + oy * (half_out + d / GRID_SIZE) + ay * (a * dir_sign / GRID_SIZE)
                    ix = math.floor((lx - land.west) * per)
                    iy = math.floor((land.north + 1.0 - ly) * per)
                    if ix < 0 or iy < 0 or ix >= w_cols or iy >= h_rows:
                        ok = False
                        break
                    w = int(land.water[iy, ix])
                    k = int(land.kind[iy, ix])
                    if w <= 0 or k != fl.WATER or w not in bodies:
                        ok = False
                        break
                    if bid == 0:
                        bid = w
                    elif w != bid:
                        ok = False
                        break
                    if float(land.height[iy, ix]) >= float(bodies[w]["level"]):
                        ok = False
                        break
                if not ok:
                    break
            if ok and bid > 0:
                lvl = float(bodies[bid]["level"])
                if body_level is None:
                    body_level = lvl
                if abs(lvl - body_level) <= 0.02:
                    wet_signs.append(dir_sign)
        if wet_signs and body_level is not None:
            out.append({"side": int(side), "level": round(body_level - float(room_floor), 3), "signs": wet_signs})
    return out


def _prop_base(prop):
    text = str(prop or "")
    for sep in ("@", ":"):
        if sep in text:
            text = text.split(sep, 1)[0]
    return text


def _is_moored_waterfront(entry, room):
    if entry.get("boat_ashore"):
        return False
    wf = entry.get("waterfront") or {}
    if str(wf.get("kind") or "") not in MOORED_WATERFRONT_KINDS or not wf.get("water_sides"):
        return False
    terrain = str(room.get("terrain", ""))
    sky = str(entry.get("sky", ""))
    if sky == "closed" or (terrain == "INDOORS" and sky != "open"):
        return False
    return True


def _load_frame_lands(input_dir):
    if not input_dir:
        return 8, {}
    path = os.path.join(input_dir, "frame_land.bin")
    if not os.path.isfile(path):
        return 8, {}
    with open(path, "rb") as handle:
        head, lands = fl.decode(handle.read())
    return int(head.get("per", 8)), lands


def resolve_overlay_moorings(layout, catalogue, overlay, input_dir="", length=3.0, footprint=0.5):
    from bake.layout_py import map_elevation, map_layout as ml
    per, lands = _load_frame_lands(input_dir)
    rooms_data = (overlay.props.get("data") or {}).get("rooms") or {}
    rooms_meta = catalogue.props.get("rooms") or {}
    changed = 0
    for rid, room in rooms_meta.items():
        key = catalogue.room_key(rid) if hasattr(catalogue, "room_key") else keys.room_key(rid, room.get("server_id"))
        entry = rooms_data.get(key)
        if not isinstance(entry, dict):
            continue
        baked = entry.get("baked_props")
        if not isinstance(baked, list):
            continue
        boats = [it for it in baked if isinstance(it, dict) and _prop_base(it.get("prop")) in ("boat", "boat_afloat")]
        if not boats:
            continue
        if not _is_moored_waterfront(entry, room):
            continue
        has_water_room = False
        free_sides = []
        for side in range(4):
            others = ml.beside(layout, rid, side)
            if others:
                for other in others:
                    other_room = rooms_meta.get(str(other)) or {}
                    if vocab.has_terrain("water", str(other_room.get("terrain", ""))):
                        has_water_room = True
            else:
                free_sides.append(side)
        frame = ml.frame_of(layout, rid)
        fl_moorings = []
        if not has_water_room and frame != ml.WORLD and str(frame) in lands:
            cell = ml.cell_of(layout, rid)
            cz = int(cell[2]) if isinstance(cell, (tuple, list)) else int(cell.z)
            floor = cz * grid.LEVEL_HEIGHT + float(map_elevation.room_floor(layout, rid))
            fl_moorings = frame_land_moorings(lands[str(frame)], per, ml.rect_of(layout, rid), floor, free_sides,
                                              length=length, footprint=footprint)
        for it in boats:
            if has_water_room:
                if it.get("prop") != "boat_afloat" or "moorings" in it:
                    changed += 1
                it["prop"] = "boat_afloat"
                it.pop("moorings", None)
            elif fl_moorings:
                if it.get("prop") != "boat_afloat" or it.get("moorings") != fl_moorings:
                    changed += 1
                it["prop"] = "boat_afloat"
                it["moorings"] = fl_moorings
            else:
                if it.get("prop") != "boat" or "moorings" in it:
                    changed += 1
                it["prop"] = "boat"
                it.pop("moorings", None)
    return changed

from __future__ import annotations

import colorsys
import hashlib
import json
import math
from functools import lru_cache
from pathlib import Path

from tools.house_lab import checks
from tools.house_lab import parts as P

ROOT = Path(__file__).resolve().parents[2]
LAYOUT_PATH = ROOT / "data" / "props" / "mural_layout.json"
RULES_PATH = ROOT / "data" / "props" / "rules.json"
PICTURES = ROOT / "assets" / "murals"
UNIT = {0: (1, 0), 90: (0, -1), 180: (-1, 0), 270: (0, 1)}
NORMAL = {0: (0, 1), 90: (1, 0), 180: (0, -1), 270: (-1, 0)}
PROBE = 0.1
TOL = 1e-6


@lru_cache(maxsize=1)
def layout() -> dict:
    return json.loads(LAYOUT_PATH.read_text())


def numbers() -> dict:
    return layout()["numbers"]


@lru_cache(maxsize=1)
def appearances() -> dict:
    return json.loads(RULES_PATH.read_text())["kinds"]["mural"]["appearances"]


def image_size(data: bytes) -> tuple[int, int] | None:
    if data[:8] == b"\x89PNG\r\n\x1a\n" and data[12:16] == b"IHDR":
        return int.from_bytes(data[16:20], "big"), int.from_bytes(data[20:24], "big")
    if data[:2] != b"\xff\xd8":
        return None
    i = 2
    while i + 9 < len(data):
        if data[i] != 0xFF:
            return None
        marker = data[i + 1]
        if marker == 0xFF:
            i += 1
            continue
        if marker in (0xD8, 0x01) or 0xD0 <= marker <= 0xD7:
            i += 2
            continue
        length = int.from_bytes(data[i + 2:i + 4], "big")
        if 0xC0 <= marker <= 0xCF and marker not in (0xC4, 0xC8, 0xCC):
            return int.from_bytes(data[i + 7:i + 9], "big"), int.from_bytes(data[i + 5:i + 7], "big")
        i += 2 + length
    return None


def picture_file(picture: str) -> Path:
    return PICTURES / f"{picture}.jpg"


@lru_cache(maxsize=None)
def aspect_of(picture: str) -> float | None:
    path = picture_file(picture)
    size = image_size(path.read_bytes()) if path.is_file() else None
    return size[0] / size[1] if size and size[1] else None


def picture_set(name: str) -> dict | None:
    look, frame = appearances().get(name), layout()["frames"].get(name)
    if look is None or frame is None:
        return None
    pieces = look.get("any") or [look["piece"]]
    ids = list(dict.fromkeys(p.removeprefix("mural_") for p in pieces))
    return {"frame": frame, "pictures": [{"id": i, "aspect": aspect_of(i)} for i in ids]}


def colour_of(picture: str) -> str:
    h = int(hashlib.sha1(picture.encode()).hexdigest()[:8], 16)
    r, g, b = colorsys.hsv_to_rgb((h % 360) / 360.0, 0.55, 0.8)
    return "".join(f"{round(c * 255):02x}" for c in (r, g, b))


def _point(run: dict, t: float, z: float) -> tuple[float, float]:
    sx, sz = run["local"]["start"]
    ux, uz = UNIT[run["local"]["yaw"]]
    nx, nz = NORMAL[run["local"]["yaw"]]
    return sx + ux * t + nx * z, sz + uz * t + nz * z


def _t_of(run: dict, x: float, z: float) -> float:
    sx, sz = run["local"]["start"]
    ux, uz = UNIT[run["local"]["yaw"]]
    return (x - sx) * ux + (z - sz) * uz


def _inside(rect, x: float, z: float) -> bool:
    return rect[0] + TOL < x < rect[2] - TOL and rect[1] + TOL < z < rect[3] - TOL


def _side(run: dict, rect) -> int:
    ends = sorted(_t_of(run, x, z) for x, z in ((rect[0], rect[1]), (rect[2], rect[3])))
    mid = (max(0.0, ends[0]) + min(run["length"], ends[1])) / 2
    for sign in (1, -1):
        x, z = _point(run, mid, sign * (P.WALL_DEPTH + 0.5) if sign < 0 else 0.5)
        if _inside(rect, x, z):
            return sign
    return 0


def face_of(side: int, depth: float) -> float:
    return 0.0 if side > 0 else -depth


def _minus(pieces: list[tuple[float, float]], cut: tuple[float, float]) -> list[tuple[float, float]]:
    out = []
    for a, b in pieces:
        if cut[1] <= a + TOL or cut[0] >= b - TOL:
            out.append((a, b))
            continue
        if cut[0] > a + TOL:
            out.append((a, cut[0]))
        if cut[1] < b - TOL:
            out.append((cut[1], b))
    return out


def _openings(run: dict) -> list[tuple[float, float]]:
    out = []
    for seg in run["segments"]:
        part = P.PARTS.get(seg["part"])
        if seg["part"] == "open_passage" or (part is not None and part.opening is not None):
            out.append((seg["start"], seg["end"]))
    return out


def least_bay() -> float:
    n = numbers()
    return n["least_picture"] + 2 * (n["margin"] + n["frame_border"])


def _band(height: float, base: float, head_share: float) -> tuple[float, float]:
    n = numbers()
    return base + height * n["foot_share"], base + height * head_share


def _union(pieces: list[tuple[float, float]]) -> list[tuple[float, float]]:
    out: list[tuple[float, float]] = []
    for a, b in sorted(pieces):
        if out and a <= out[-1][1] + TOL:
            out[-1] = (out[-1][0], max(out[-1][1], b))
        else:
            out.append((a, b))
    return out


def space_of(room: dict) -> str:
    return f"{room['hall'] or room['key']}@{room['storey']}"


def bays(doc: dict) -> list[dict]:
    n = numbers()
    depth = doc["inputs"]["wall_depth"]
    rooms = {r["key"]: r for r in doc["rooms"]}
    seams = checks.seam_clears(doc)
    blockers = [(k, b) for k, b in checks.standing(doc["placements"]) if k not in seams]
    out = []
    for run in doc["runs"]:
        if run["kind"] == "open":
            continue
        height = run["top"] - run["base"]
        y0, y1 = _band(height, run["base"], max(n["head_share"], n["centre_head_share"]))
        walls: dict[tuple[str, int], dict] = {}
        for key in run["rooms"]:
            room = rooms.get(key)
            if not key or room is None or room["decorative"] or room["storey"] != run["storey"]:
                continue
            side = _side(run, room["rect"])
            if side == 0:
                continue
            ends = sorted(_t_of(run, x, z) for x, z in ((room["rect"][0], room["rect"][1]), (room["rect"][2], room["rect"][3])))
            wall = walls.setdefault((space_of(room), side), {"name": room["hall"] or key, "rooms": [], "pieces": []})
            wall["rooms"].append(key)
            wall["pieces"].append((max(0.0, ends[0]), min(run["length"], ends[1])))
        for (space, side), wall in sorted(walls.items()):
            face = face_of(side, depth)
            pieces = _union(wall["pieces"])
            for cut in _openings(run):
                pieces = _minus(pieces, cut)
            z0, z1 = sorted((face, face + side * PROBE))
            for _, box in blockers:
                if box[1][1] <= y0 + TOL or box[0][1] >= y1 - TOL:
                    continue
                corners = [_point(run, t, z) for t in (0.0, run["length"]) for z in (z0, z1)]
                lo = (min(c[0] for c in corners), min(c[1] for c in corners))
                hi = (max(c[0] for c in corners), max(c[1] for c in corners))
                if box[1][0] <= lo[0] + TOL or box[0][0] >= hi[0] - TOL or box[1][2] <= lo[1] + TOL or box[0][2] >= hi[1] - TOL:
                    continue
                ts = sorted(_t_of(run, x, z) for x in (box[0][0], box[1][0]) for z in (box[0][2], box[1][2]))
                pieces = _minus(pieces, (ts[0], ts[-1]))
            i = 0
            for a, b in pieces:
                if b - a < least_bay() - TOL:
                    continue
                count = max(1, math.ceil((b - a) / n["most_bay"] - TOL))
                for k in range(count):
                    t0, t1 = a + (b - a) * k / count, a + (b - a) * (k + 1) / count
                    out.append({"key": f"{run['key']}/{wall['name']}/{i}", "run": run["key"], "rooms": sorted(wall["rooms"]),
                                "space": space, "side": side, "face": face,
                                "t": [round(t0, 4), round(t1, 4)], "base": run["base"], "height": height,
                                "storey": run["storey"], "yaw": run["local"]["yaw"]})
                    i += 1
    return out


def _plan_segment(doc_runs: dict, bay: dict) -> tuple[tuple[float, float], tuple[float, float]]:
    run = doc_runs[bay["run"]]
    return _point(run, bay["t"][0], bay["face"]), _point(run, bay["t"][1], bay["face"])


def _seg_dist(a, b) -> float:
    (ax0, az0), (ax1, az1) = a
    (bx0, bz0), (bx1, bz1) = b
    dx = max(min(bx0, bx1) - max(ax0, ax1), min(ax0, ax1) - max(bx0, bx1), 0.0)
    dz = max(min(bz0, bz1) - max(az0, az1), min(az0, az1) - max(bz0, bz1), 0.0)
    return math.hypot(dx, dz)


def neighbours(doc: dict, rows: list[dict]) -> dict[str, set[str]]:
    reach = numbers()["neighbour_reach"]
    runs = {r["key"]: r for r in doc["runs"]}
    segs = {r["key"]: _plan_segment(runs, r) for r in rows}
    out = {r["key"]: set() for r in rows}
    for i, a in enumerate(rows):
        for b in rows[i + 1:]:
            if a["space"] == b["space"] and _seg_dist(segs[a["key"]], segs[b["key"]]) <= reach + TOL:
                out[a["key"]].add(b["key"])
                out[b["key"]].add(a["key"])
    return out


def entrance(doc: dict, space: str, bay_rows: list[dict]) -> dict | None:
    runs = {r["key"]: r for r in doc["runs"]}
    rooms = {r["key"]: r for r in doc["rooms"]}
    members = {r["key"] for r in doc["rooms"] if space_of(r) == space}
    best = None
    for d in doc["doors"]:
        run = runs[d["run"]]
        inside = [k for k in run["rooms"] if k in members]
        if not inside:
            continue
        side = _side(run, rooms[inside[0]]["rect"])
        if side == 0:
            continue
        width = d["clear"][1] - d["clear"][0]
        rank = (run["kind"] != "exterior", -width, d["key"])
        if best is None or rank < best[0]:
            mid = (d["clear"][0] + d["clear"][1]) / 2
            nx, nz = NORMAL[run["local"]["yaw"]]
            best = (rank, {"door": d["key"], "run": run["key"], "at": _point(run, mid, 0.0), "inward": (nx * side, nz * side)})
    return best[1] if best else None


def facing(doc: dict, bay_rows: list[dict], space: str) -> str | None:
    door = entrance(doc, space, bay_rows)
    if door is None:
        return None
    runs = {r["key"]: r for r in doc["runs"]}
    ex, ez = door["at"]
    ix, iz = door["inward"]
    found = []
    for bay in bay_rows:
        if bay["space"] != space:
            continue
        nx, nz = NORMAL[bay["yaw"]]
        if abs(nx * bay["side"] + ix) > TOL or abs(nz * bay["side"] + iz) > TOL:
            continue
        (ax, az), (bx, bz) = _plan_segment(runs, bay)
        far = ((ax + bx) / 2 - ex) * ix + ((az + bz) / 2 - ez) * iz
        off = abs(((ax + bx) / 2 - ex) * iz - ((az + bz) / 2 - ez) * ix)
        found.append((-round(far, 3), round(off, 3), bay["key"]))
    return min(found)[2] if found else None


def _room(bay: dict, centre: bool) -> tuple[float, float, float, float]:
    n = numbers()
    y0, y1 = _band(bay["height"], bay["base"], n["centre_head_share"] if centre else n["head_share"])
    border = n["frame_border"]
    return bay["t"][1] - bay["t"][0] - 2 * n["margin"] - 2 * border, y1 - y0 - 2 * border, y0, y1


def size_in(bay: dict, aspect: float, centre: bool) -> tuple[float, float, float, float]:
    room_w, room_h, y0, y1 = _room(bay, centre)
    w = min(room_w, room_h * aspect)
    h = w / aspect
    return w, h, (bay["t"][0] + bay["t"][1]) / 2, (y0 + y1) / 2


def misfit(bay: dict, aspect: float, centre: bool) -> float:
    room_w, room_h, _, _ = _room(bay, centre)
    return round(abs(math.log(aspect * room_h / room_w)), 6)


def lay(doc: dict) -> tuple[list[dict], list[dict], list[dict], list[dict]]:
    n = numbers()
    chosen = picture_set(doc["art"])
    if chosen is None:
        return [], [], [], [{"code": "art_set_unknown", "run": "", "interval": [], "piece": doc["art"],
                         "reason": f"no picture set {doc['art']} in {LAYOUT_PATH.name}"}]
    unread = [p["id"] for p in chosen["pictures"] if p["aspect"] is None]
    if unread:
        return [], [], [], [{"code": "art_picture_unread", "run": "", "interval": [], "piece": doc["art"],
                         "reason": f"no picture file with a size for {', '.join(unread)} in {PICTURES.name}"}]
    pictures = chosen["pictures"]
    rows = bays(doc)
    near = neighbours(doc, rows)
    centres = {facing(doc, rows, space) for space in sorted({b["space"] for b in rows})} - {None}
    order = sorted(rows, key=lambda b: (b["key"] not in centres, b["key"]))
    given: dict[str, dict] = {}
    fit: dict[str, tuple[bool, dict, list]] = {}
    for bay in order:
        centre = bay["key"] in centres
        sizes = {p["id"]: size_in(bay, p["aspect"], centre) for p in pictures}
        readable = [(i, p) for i, p in enumerate(pictures) if min(sizes[p["id"]][:2]) >= n["least_picture"] - TOL]
        if readable:
            fit[bay["key"]] = (centre, sizes, [(misfit(bay, p["aspect"], centre), i, p) for i, p in readable])
    changed = True
    while changed:
        changed = False
        for bay in order:
            if bay["key"] not in fit:
                continue
            taken = {given[k]["id"] for k in near[bay["key"]] if k in given}
            held = given.get(bay["key"])
            others: dict[str, int] = {}
            for k, p in given.items():
                if k != bay["key"]:
                    others[p["id"]] = 1 + others.get(p["id"], 0)
            free = [(m, others.get(p["id"], 0), i, p) for m, i, p in fit[bay["key"]][2] if p["id"] not in taken]
            if not free:
                continue
            best = min(free, key=lambda f: f[:3])[3]
            if held is not best:
                given[bay["key"]] = best
                changed = True
    plain, pieces, out = [], [], []
    runs = {r["key"]: r for r in doc["runs"]}
    for bay in order:
        if bay["key"] not in fit:
            continue
        centre, sizes, _ = fit[bay["key"]]
        pic = given.get(bay["key"])
        if pic is None:
            plain.append({"bay": bay["key"], "space": bay["space"], "run": bay["run"], "t": bay["t"],
                          "beside": sorted(k for k in near[bay["key"]] if k in given),
                          "reason": f"every picture of {doc['art']} it can hold hangs beside it already"})
            continue
        w, h, t, y = sizes[pic["id"]]
        run = runs[bay["run"]]
        side, face = bay["side"], bay["face"]
        fd, pd, border = n["frame_depth"], n["panel_depth"], n["frame_border"]
        key = f"mural/{bay['key']}"
        source = {"bay": bay["key"], "run": bay["run"], "rooms": bay["rooms"], "picture": pic["id"], "set": doc["art"],
                  "centrepiece": centre, "rule": "one picture a bay, the one whose proportion best fits the bay, then the one hung least, filling its band"}
        for name, part, z_near, z_far, sw, sh, material in (
                ("frame", "mural_frame", 0.0, fd, w + 2 * border, h + 2 * border, chosen["frame"]),
                ("panel", "mural_panel", fd, fd + pd, w, h, P.material("mural_panel"))):
            za, zb = face + side * z_near, face + side * z_far
            cx, cz = _point(run, t, (za + zb) / 2)
            pieces.append({"key": f"{key}/{name}", "part": part, "centre": (cx, y, cz), "size": (sw, sh, abs(zb - za)),
                           "yaw": float(run["local"]["yaw"]), "storey": bay["storey"], "material": material,
                           "colour": colour_of(pic["id"]) if name == "panel" else "", "source": source,
                           "picture": pic["id"] if name == "panel" else "", "facing": side})
        out.append({"key": key, "bay": bay["key"], "space": bay["space"], "rooms": bay["rooms"], "run": bay["run"],
                    "side": side, "t": [round(t - w / 2, 4), round(t + w / 2, 4)], "y": [round(y - h / 2, 4), round(y + h / 2, 4)],
                    "picture": pic["id"], "aspect": pic["aspect"], "centrepiece": centre})
    return pieces, sorted(out, key=lambda r: r["key"]), sorted(plain, key=lambda r: r["bay"]), []

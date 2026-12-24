from __future__ import annotations

import math

WALLS = frozenset(("wall", "wall_half", "plain_end", "mono_wall", "storey_course", "base_course", "ashlar", "ashlar_half", "ashlar_end"))
RAILS = frozenset(("sill_beam", "top_rail", "mid_rail"))
POSTS = frozenset(("stud", "gable_post"))
QUOINS = frozenset(("quoin", "pier_corner"))
SHADOW = ("shadow", "74553a")
CEILING_UNDER = 0.1
EAVE_REACH = 0.5
KEPT_DARK = frozenset(("shadow", "timber", "iron", "oak"))
DARKEST = 84.0
SLATE = (0x5a, 0x56, 0x50)
SLATE_LIGHT = 0.3 * 0x5a + 0.6 * 0x56 + 0.1 * 0x50
SLANTS = frozenset(("bargeboard", "gable_beam"))
PANES = frozenset(("blind_glass", "window_pane", "arrow_slit"))
ROOFS = frozenset(("roof_plane", "thatch_ridge", "ridge", "chimney", "dormer_roof", "dormer_wall", "tower_core", "tower_cap", "tower_band", "roof_parapet", "roof_walk", "parapet"))
LEAST_WALL = 1.5
BRIDGED = 4.3
TIMBER_WIDTH = 0.42
TIMBER_PROUD = 0.14
PANE_PROUD = 0.09
DOOR = ("oak", "3b2a1e")
FACES_DOWN = -0.2


def _lifted(kind: str, colour: str) -> str:
    if not colour or kind in KEPT_DARK:
        return colour
    red, green, blue = (int(colour[i:i + 2], 16) for i in (0, 2, 4))
    light = 0.3 * red + 0.6 * green + 0.1 * blue
    if light >= DARKEST:
        return colour
    share = (DARKEST - light) / (SLATE_LIGHT - light)
    return "".join(f"{round(value + (slate - value) * share):02x}" for value, slate in zip((red, green, blue), SLATE, strict=True))


def _turn(row: dict) -> list[list[float]]:
    yaw, pitch, roll = (math.radians(row.get(key, 0.0)) for key in ("yaw", "pitch", "roll"))
    cy, sy, cx, sx, cz, sz = math.cos(yaw), math.sin(yaw), math.cos(pitch), math.sin(pitch), math.cos(roll), math.sin(roll)
    return [[cy * cz + sy * sx * sz, sy * sx * cz - cy * sz, sy * cx],
            [cx * sz, cx * cz, -sx],
            [cy * sx * sz - sy * cz, sy * sz + cy * sx * cz, cy * cx]]


def placed(row: dict, points: list) -> list[list[float]]:
    basis, origin = _turn(row), row["origin"]
    return [[sum(basis[i][k] * p[k] for k in range(3)) + origin[i] for i in range(3)] for p in points]


def _normal(face: list) -> list[float]:
    a, b, c = face[0], face[1], face[2]
    u, v = [b[i] - a[i] for i in range(3)], [c[i] - a[i] for i in range(3)]
    n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]
    size = math.sqrt(sum(x * x for x in n)) or 1.0
    return [x / size for x in n]


def _solid(row: dict) -> list[list[list[float]]]:
    if row["shape"] == "hull":
        points, faces = row["points"], row["faces"]
    else:
        x, y, z = (v / 2 for v in row["size"])
        points = [[sx * x, sy * y, sz * z] for sy in (-1, 1) for sx, sz in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
        if row["shape"] == "prism":
            points = [[p[0] if p[1] < 0 else (row.get("apex", 0.5) - 0.5) * 2 * x, p[1], p[2]] for p in points]
        faces = [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7], [3, 2, 1, 0]]
    standing = placed(row, points)
    middle = [sum(p[i] for p in standing) / len(standing) for i in range(3)]
    out = []
    for face in faces:
        corners = []
        for at in face:
            if not corners or max(abs(a - b) for a, b in zip(standing[at], corners[-1], strict=False)) > 1e-6:
                corners.append(standing[at])
        if len(corners) > 2 and corners[0] == corners[-1]:
            corners.pop()
        if len(corners) < 3:
            continue
        normal = _normal(corners)
        if sum(normal[i] * (corners[0][i] - middle[i]) for i in range(3)) < 0:
            corners.reverse()
            normal = [-v for v in normal]
        out.append((corners, normal))
    return out


def _front(row: dict, proud: float = 0.0, least: float = 0.0) -> list[list[float]]:
    x, y, z = row["size"][0] / 2, row["size"][1] / 2, row["size"][2] / 2 + proud
    if least:
        x, y = max(x, least / 2), max(y, least / 2)
    return placed(row, [[-x, -y, z], [x, -y, z], [x, y, z], [-x, y, z]])


def _runs(rows: list[dict], gap: float) -> list[dict]:
    lines: dict[tuple, list[dict]] = {}
    for row in rows:
        yaw = math.radians(row["yaw"])
        nx, nz = math.sin(yaw), math.cos(yaw)
        x, y, z = row["origin"]
        w, h, d = row["size"]
        key = (round(row["yaw"]) % 360, round((x * nx + z * nz + d / 2) * 4), round((y - h / 2) * 20), round((y + h / 2) * 20),
               row["material"], row.get("colour", ""))
        lines.setdefault(key, []).append({"row": row, "at": x * nz - z * nx, "face": x * nx + z * nz + d / 2, "n": (nx, nz)})
    out = []
    for held in lines.values():
        held.sort(key=lambda each: each["at"])
        spans: list[list[float]] = []
        for each in held:
            low, high = each["at"] - each["row"]["size"][0] / 2, each["at"] + each["row"]["size"][0] / 2
            if spans and low - spans[-1][1] <= gap:
                spans[-1][1] = max(spans[-1][1], high)
            else:
                spans.append([low, high])
        row, (nx, nz) = held[0]["row"], held[0]["n"]
        face = max(each["face"] for each in held)
        for low, high in spans:
            along = (low + high) / 2
            out.append({**row, "origin": [face * nx + along * nz, row["origin"][1], face * nz - along * nx], "size": [high - low, row["size"][1], 0.0]})
    return out


def _upright(row: dict) -> bool:
    return row["shape"] == "box" and not row.get("pitch") and not row.get("roll")


def nearest_wall(row: dict, walls: list[dict]) -> dict | None:
    if not walls:
        return None
    return min(walls, key=lambda wall: (wall["origin"][0] - row["origin"][0]) ** 2 + (wall["origin"][2] - row["origin"][2]) ** 2 + (wall["origin"][1] - row["origin"][1]) ** 2)


def small_form(rows: list[dict], rects: list[list[float]] | None = None) -> dict:
    drawn = [row for row in rows if row["shape"] != "anchor"]
    faces: list[tuple[str, str, list]] = []

    def add(row: dict, corners: list) -> None:
        faces.append((row["material"], _lifted(row["material"], row.get("colour", "")), corners))

    walls = [row for row in drawn if row["part"] in WALLS and _upright(row) and row["role"] != "solid" and row["size"][1] >= LEAST_WALL]

    def shows(post: dict, normal: list) -> bool:
        reach = post["size"][0] / 2 + 0.5
        return any(_turn(wall)[0][2] * normal[0] + _turn(wall)[2][2] * normal[2] > 0.9 and
                   all(abs(wall["origin"][i] - post["origin"][i]) <= reach + wall["size"][0] / 2 for i in (0, 2)) for wall in walls)

    for run in _runs(walls, BRIDGED):
        run = dict(run, size=[run["size"][0], run["size"][1] + 0.9, 0.0])
        add(run, _front(run))
    timber = [row for row in drawn if row["material"] == "timber"]
    for run in _runs([row for row in timber if row["part"] in RAILS and _upright(row)], 0.7):
        add(run, _front(run, TIMBER_PROUD, TIMBER_WIDTH))
    for row in timber:
        if row["part"] in POSTS or row["part"] in SLANTS:
            add(row, _front(row, TIMBER_PROUD, TIMBER_WIDTH))
        elif row["part"].startswith("post_"):
            for corners, normal in _solid(row):
                if abs(normal[1]) < 0.5 and shows(row, normal):
                    add(row, corners)
    for row in drawn:
        if row["part"] in QUOINS and _upright(row):
            wall = nearest_wall(row, walls)
            leaf = dict(row, material=wall["material"], colour=wall.get("colour", "")) if wall else row
            for corners, normal in _solid(row):
                if abs(normal[1]) < 0.5:
                    add(leaf, corners)
    for row in drawn:
        if row["part"] == "shutter":
            add(row, _front(row, TIMBER_PROUD))
        elif row["part"] == "gable":
            for corners, normal in _solid(row):
                if abs(normal[1]) < 0.5:
                    add(row, corners)
        elif row["part"] in ROOFS:
            for corners, normal in _solid(row):
                if normal[1] > FACES_DOWN:
                    add(row, corners)
        elif row["part"] == "door" and row["key"].endswith("/lintel"):
            top = row["origin"][1] - row["size"][1] / 2
            leaf = dict(row, material=DOOR[0], colour=DOOR[1], origin=[row["origin"][0], top / 2, row["origin"][2]], size=[row["size"][0], top, row["size"][2]])
            add(leaf, _front(leaf))
    held = [row for row in drawn if row["part"] in WALLS and _upright(row)]
    for x0, z0, x1, z1 in rects or ():
        near = [row["origin"][1] + row["size"][1] / 2 for row in held if x0 - EAVE_REACH <= row["origin"][0] <= x1 + EAVE_REACH and z0 - EAVE_REACH <= row["origin"][2] <= z1 + EAVE_REACH]
        tops = near or [row["origin"][1] + row["size"][1] / 2 for row in held]
        if tops:
            y = max(tops) - CEILING_UNDER
            faces.append((SHADOW[0], SHADOW[1], [[x0, y, z0], [x0, y, z1], [x1, y, z1], [x1, y, z0]]))
    paints = sorted({(kind, colour) for kind, colour, _ in faces})
    at = {paint: i for i, paint in enumerate(paints)}
    panes = [row for row in drawn if row["part"] in PANES and row["size"][1] > 0.1]
    return {
        "paints": [list(paint) for paint in paints],
        "faces": [[at[kind, colour], *(round(v, 2) for corner in corners for v in corner)] for kind, colour, corners in faces],
        "panes": [[round(v, 2) for v in (*_front(row, PANE_PROUD)[0], row["size"][0], row["size"][1], row["yaw"])] for row in panes],
    }

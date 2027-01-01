from __future__ import annotations

from tools.house_lab import hull

HALF_BAY = 1.2
TIE = 2.34
PEAK = 3.55


def piece(source: dict, key: str, geometry: tuple, part: str = "roof_plane") -> dict:
    points, faces = geometry
    limits = [(min(axis), max(axis)) for axis in zip(*points, strict=True)]
    centre = [round((low + high) / 2, 5) for low, high in limits]
    local = [[round(v - c, 5) for v, c in zip(point, centre, strict=True)] for point in points]
    row = dict(source, key=f"{source['key']}/{key}", origin=centre, size=[round(hi - lo, 5) for lo, hi in limits], points=local, faces=faces, part=part)
    if part != "roof_plane":
        row.update(material="timber", colour="75452b")
    return row


def slope(source: dict, name: str, poly: list, base: tuple, thick: float) -> dict:
    top = (base[0] + thick, *base[1:])
    return piece(source, name, hull.column(poly, base, [top]))


def hood(source: dict, door, wall: float, base: tuple, thick: float, low: float, high: float, drip: float, back: float) -> list:
    centre = door.at
    lift = door.height - 2.1
    peak = PEAK + hull.at(base, centre, wall) - 2.55 - thick
    edge = hull.at(base, centre, drip)
    rise = (peak - edge) / HALF_BAY
    tie = TIE + lift
    if rise <= 0 or peak >= hull.at(base, centre, back) or not low < centre - HALF_BAY < centre + HALF_BAY < high:
        raise ValueError("the cross gable must meet the north roof before the ridge and between both verges")
    rows = []
    for sign, end, side in ((-1, low, "west"), (1, high, "east")):
        x = centre + sign * HALF_BAY
        wing = hull.rect(min(end, x), max(end, x), drip, back)
        rows.append(slope(source, side, wing, base, thick))
        bay = hull.rect(min(x, centre), max(x, centre), drip, back)
        plane = (peak + sign * rise * centre, -sign * rise, 0)
        for word, roof, other in (("main", base, plane), ("hood", plane, base)):
            poly = hull.lowest(bay, other, [roof])
            rows.append(slope(source, f"{word}-{side}", poly, roof, thick))
    under = [(peak + sign * rise * centre, -sign * rise, 0) for sign in (-1, 1)]
    for name, z, bottom, depth in (("tympanum", wall, base, 0.15), ("gable", drip + 0.04, (tie + 0.12, 0, 0), 0.09)):
        poly = hull.rect(centre - HALF_BAY, centre + HALF_BAY, z, z + depth)
        rows.append(piece(source, name, hull.column(poly, bottom, under), "gable"))
    jamb = door.width / 2 + 0.1
    half = jamb + 0.06
    if peak - rise * half <= tie:
        raise ValueError("the entrance tie cannot seat above the jambs")
    tie_plan = hull.rect(centre - half, centre + half, drip + 0.01, drip + 0.17)
    rows.append(piece(source, "tie", hull.column(tie_plan, (tie, 0, 0), [(tie + 0.12, 0, 0), *under]), "gable_beam"))
    for sign in (-1, 1):
        x = centre + sign * jamb
        z0, z1 = drip + 0.09, wall - 0.1
        grade = -0.5 / (z1 - z0)
        plan = hull.rect(x - 0.06, x + 0.06, z0, z1)
        bottom = (tie - 0.12 - grade * z0, 0, grade)
        top = (tie + 0.06 - grade * z0, 0, grade)
        rows.append(piece(source, f"brace-{sign}", hull.column(plan, bottom, [top, (tie, 0, 0)]), "gable_beam"))
    return rows


def north_slope(row: dict, door, wall: float, overhang: float | None) -> list:
    points = [[a + b for a, b in zip(row["origin"], p, strict=True)] for p in row["points"]]
    low, high = min(p[0] for p in points), max(p[0] for p in points)
    drip, back = min(p[2] for p in points), max(p[2] for p in points)
    eave = [y for _, y, z in points if z == drip]
    ridge = min(y for _, y, z in points if z == back)
    grade = (ridge - min(eave)) / (back - drip)
    base = (ridge - back * grade, 0, grade)
    thick = max(eave) - min(eave)
    if overhang is None:
        return hood(row, door, wall, base, thick, low, high, drip, back)
    return [slope(row, "short", hull.rect(low, high, wall - overhang, back), base, thick)]


def pitched(rows: list, door, wall: float, overhang: float | None) -> list:
    """The roof of a pasture house: its stated overhang before the door, or with none stated a braced hood."""
    planes = [row for row in rows if row["part"] == "roof_plane"]
    if len(planes) != 2 or door.side != "north":
        raise ValueError("the pasture entrance needs a two-plane roof facing north")
    front = min(planes, key=lambda row: row["origin"][2])
    if front["size"][0] <= front["size"][2] or front["yaw"]:
        raise ValueError("the pasture entrance needs a ridge along its door")
    made = []
    for row in rows:
        if row["part"] in ("roof_plane", "ridge"):
            row = dict(row, colour="a06b49" if overhang is None else "768388")
        if row["key"] == front["key"]:
            made.extend(north_slope(row, door, wall, overhang))
        else:
            if row["part"] in ("chimney", "chimney_cap", "chimney_pot"):
                row = dict(row, colour="615b50" if row["part"] == "chimney" else "403932")
            made.append(row)
    return made

"""The lead round a stack that comes through a roof: an apron on the covering and an upstand against the stone, cut to every slope it meets."""
from __future__ import annotations

from tools.house_lab import hull as H

APRON, LEAD = 0.16, 0.03
STEP_OUT, STEP_HIGH = 0.03, 0.18
RIM = (("apron", APRON, LEAD), ("upstand", STEP_OUT, STEP_HIGH))
LEAST = 1e-4


def slope_of(row: dict) -> tuple[list, tuple]:
    """A piece of the covering as its outline seen from above and the plane of its top."""
    points = [[a + b for a, b in zip(point, row["origin"], strict=True)] for point in row["points"]]
    top = max(([points[i] for i in face] for face in row["faces"]), key=lambda face: H._newell(face)[1])
    x, y, z = H._newell(top)
    px, py, pz = top[0]
    return H.ccw(H.plan(top)), (py + (x * px + z * pz) / y, -x / y, -z / y)


def around(west: float, east: float, north: float, south: float, out: float) -> dict[str, list]:
    return {"north": H.rect(west - out, east + out, north - out, north), "south": H.rect(west - out, east + out, south, south + out),
            "west": H.rect(west - out, west, north, south), "east": H.rect(east, east + out, north, south)}


def flashed(stack: dict, roof: list[dict]) -> list[dict]:
    (x, _, z), (wide, _, deep) = stack["origin"], stack["size"]
    if round(stack["yaw"]) % 180:
        wide, deep = deep, wide
    shaft = (x - wide / 2, x + wide / 2, z - deep / 2, z + deep / 2)
    slopes = [slope_of(row) for row in roof if row["part"] == "roof_plane"]
    found = []
    for name, out, high in RIM:
        for side, strip in around(*shaft, out).items():
            for poly, (c, px, pz) in slopes:
                part = H.intersect(poly, strip)
                if len(part) < 3 or abs(H.area(part)) < LEAST:
                    continue
                points, faces = H.column(part, (c - LEAD, px, pz), [(c + high, px, pz)])
                low, top = H.bounds(points)
                middle = [round((a + b) / 2, 4) for a, b in zip(low, top, strict=True)]
                found.append({"key": f"{stack['key']}/flashing/{name}-{side}-{len(found)}", "part": "flashing", "shape": "hull", "role": "cutaway", "layer": "roof", "origin": middle,
                              "size": [round(b - a, 4) for a, b in zip(low, top, strict=True)], "yaw": 0.0, "pitch": 0.0, "material": "lead",
                              "points": [[round(a - b, 4) for a, b in zip(point, middle, strict=True)] for point in points], "faces": faces})
    return found

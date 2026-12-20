from __future__ import annotations

from tools.house_lab import far, plan, scale, town

SCHEMA = "house-lab-town-1"
KEEP = ("key", "part", "shape", "size", "apex", "role", "material", "group", "origin", "yaw", "pitch", "roll", "colour", "points", "faces")


def _place(p: dict) -> dict:
    return {k: p[k] for k in KEEP if k in p}


def _house(t: town.Town, h: town.House) -> dict:
    fixture = h.fixture if h.fixture is not None else town._design(h.key, "full")
    doc = plan.build(fixture, 0)
    street_keys = {s.key for s in t.streets}
    return {
        "key": h.key, "about": h.about, "street": h.street, "role": h.role, "base": h.base, "size_class": h.size_class,
        "design": h.design, "scale": float(h.scale), "at": [float(h.at[0]), float(h.at[1])],
        "footprint": [float(h.footprint[0]), float(h.footprint[1])], "extent": list(h.extent()),
        "abut": list(h.plain.abut if h.plain else ()), "hidden": list(h.hidden), "rows": list(h.rows),
        "outer": h.street not in street_keys, "real": h.fixture is not None, "fixture": fixture.key,
        "origin": [float(h.at[0] + fixture.pivot[0]), 0.0, float(h.at[1] + fixture.pivot[1])],
        "door_foot": list(scale.door_foot(doc)),
        "placements": [_place(p) for p in doc["placements"]],
        "far": [_place(p) for p in far.far_of(fixture, doc)["placements"]],
        "inputs": {"tint": doc["inputs"]["tint"], "roof_pitch": doc["inputs"]["roof_pitch"],
                   "family": doc["inputs"]["family"], "old": doc["inputs"]["old"]},
        "variation": {"seed": h.variation.seed, "amount": h.variation.amount},
        "markers": [{"key": m["key"], "kind": m["kind"], "at": m["at"], **({"yaw": m["yaw"]} if "yaw" in m else {})}
                    for m in doc["markers"]],
        "sockets": [{"at": s["at"]} for s in doc["sockets"]],
    }


def build_dump(t: town.Town | None = None) -> dict:
    t = t or town.build_town()
    houses = [_house(t, h) for h in t.houses]
    return {
        "schema": SCHEMA,
        "far_from": float(scale.dial().distance[1]),
        "streets": [{"key": s.key, "kind": s.kind, "rect": list(s.rect()), "slope": float(s.slope)} for s in t.streets],
        "rings": [{"key": r.key, "kind": r.kind, "rect": [float(v) for v in r.rect],
                   "gates": [[float(a), float(b)] for a, b in r.gates], "thick": float(r.thick)} for r in t.rings],
        "props": [{"key": p.key, "kind": p.kind, "x": float(p.x), "z": float(p.z), "radius": float(p.radius)} for p in t.props],
        "camp": [float(v) for v in t.camp],
        "lots": [{"key": h["key"], "rect": h["extent"], "role": h["role"], "real": h["real"]} for h in houses],
        "houses": houses,
    }

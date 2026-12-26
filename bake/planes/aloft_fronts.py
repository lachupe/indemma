"""The model at a way in off a deck up a tree (heights.json `fixed`, kind "aloft"): one walks from a branch into a hollow trunk or a tree
house, so the model stands on the land under the deck and its way in is at the deck's floor, on its face. Where the two cannot both be, the way in
is at the deck and the base in the land (sized()).

frames() gives such a room the frame a plate gives a room of the land (its middle, its size, its floor). stand() finds the front's place beyond
the deck's side line. It lays no land: the row's `rise` says how far the model's base stands under the deck's floor (negative), which the game
adds to the room's floor (BuildingFront.rise_of(), ModelFooting.seat()). The size stays under the size rule (building_size.near_size(), facts
building.size): the model is scaled evenly, never past size_of(). building_fronts.lay_all() calls it for every front of such a room."""
import numpy as np

from bake.planes import building_fronts as bf
from bake.planes import building_size, front_rules, house_faults
from bake.planes import mouth_land as ml
from bake.room_rules import model_doors
from bake.shared.grid import CELL_UNITS as CELL
from bake.shared.grid import east_cells, north_cells

WAY_TALL = 3.5
OWN_WAY_LEAST = 1.0
MEETS = 0.05
SHARES = np.round(np.arange(1.0, bf.SHRINK[-1] - 0.001, -0.005), 3)
ON_THE_LAND = "a room up a tree: the model stands on the land as it is, its way in at the deck"
TOO_LOW = "the model is too low for a way in at the deck"


def frames(fixed):
    """{room: {"c", "middle", "part", "f", "tilt"}} of heights.json's `fixed` rows of kind "aloft", from their `rect` (cells). Pure."""
    out = {}
    for room, row in (fixed or {}).items():
        if row.get("kind") != "aloft" or not row.get("rect"):
            continue
        west, south, wide, high = (float(v) for v in row["rect"])
        middle = [west + wide / 2.0, south + high / 2.0]
        out[str(room)] = {"c": middle, "middle": middle, "part": [wide * CELL, high * CELL], "f": float(row["floor"]), "tilt": [0.0, 0.0]}
    return out


def model_of(m, width, depth):
    """(height, height of its own way in's foot over its base) units of the front `m`'s model drawn `width` by `depth`; the height None where
    nothing measures it, the foot 0 where the model has no way in of its own up on its front (OWN_WAY_LEAST units of the file over its base:
    lower is a door on the ground, its step or its plinth)."""
    path = m.get("model_file")
    size = building_size.model_size(path) if path else None
    if not size:
        return (float(m["near_tall"]) if m.get("near_tall") else None), 0.0
    scale = min(width / size[0], depth / size[2])
    sill = float(model_doors.opening(path, "front").get("sill", 0.0))
    return size[1] * scale, sill * scale if sill >= OWN_WAY_LEAST else 0.0


def sized(width, depth, tall, sill, lift_of):
    """[(share, lift)] the model may stand at, the best first, [] where it is too low: `lift_of(width, depth)` is how far the lowest land
    under its box lies under the deck, `lift` how far its base stands under the deck.
    A model with a way in of its own up on its front (`sill`) has that way in at the deck and nowhere else: at the largest share that also has
    its base on the land; where the land is too near for that, at the least share, its base in the land.
    Any other model stands on the land at the largest share of SHRINK that leaves WAY_TALL of it over the deck."""
    if sill > 0.0:
        sunk = [(sill * s - lift_of(width * s, depth * s), float(s)) for s in SHARES]
        fits = [s for deep, s in sunk if abs(deep) <= MEETS]
        if not fits:
            fits = [s for deep, s in reversed(sunk) if np.isfinite(deep) and deep > 0.0]
        return [(s, sill * s) for s in fits[:1]]
    shares = [(s, lift_of(width * s, depth * s)) for s in bf.SHRINK]
    return [(s, lift) for s, lift in shares if np.isfinite(lift) and (tall is None or tall * s >= lift + WAY_TALL)]


def stand(m, plate, land, win, box, keep, wet, house_doors, held, houses=(), class_water=None):
    """(None, row, None) as building_fronts.lay() gives a front no land is laid for. `keep`: the points of the window no model stands on
    (held land, water, walks, cores, thresholds), `wet` its water, `house_doors` those it may stand on; `held` (in place) takes the box, so no
    later front moves the land under it. The spots along the side are tried from the doorway's own; where none is free the model stays at its doorway,
    never dropped (ADR 0216), and `moved` says why."""
    j0, j1, i0, i1 = win
    jj, ii = np.mgrid[j0:j1, i0:i1]
    out, along, run = ml.frame(plate, m["side"], east_cells(box, ii), north_cells(box, jj))
    floor, ground = ml.door_floor(plate), land.astype(np.float64)
    width, depth = front_rules.size_of(m)
    tall, sill = model_of(m, width, depth)
    at0 = bf.along_of(m, run, width)
    row = {"key": m["key"], "room": m["room"], "side": m["side"], "piece": m["piece"], "along": 0.0}
    if m.get("hand"):
        row["hand"] = dict(m["hand"])

    def lift_at(at):
        return lambda wide, deep: bf.box_air(ground, out, along - at, floor, deep, wide)

    def taken(at, wide, deep):
        if (bf.rect(out, along, at, wide, deep) & keep & ~house_doors).any():
            return "land that is another's"
        if bf.box_wet(class_water, out, along - at, deep, wide, (j0, i0)):
            return bf.WATER_UNDER
        over = house_faults.clash(house_faults.box_cells({"width": wide, "depth": deep, "along": at}, m["side"], plate), str(m["room"]), houses)
        return "its box would stand over %s" % over if over else ""

    def placed(at, share, lift):
        wide, deep = width * share, depth * share
        row.update(width=round(wide, 2), depth=round(deep, 2), rise=-round(float(lift), 4) + 0.0, unlaid=ON_THE_LAND)
        if at:
            row["along"] = round(at, 2)
        if abs(at - at0) > 1e-9:
            row["slid"] = round(at - at0, 2)
        held[bf.rect(out, along, at, wide, deep)] = True
        return None, row, None

    why = ""
    for at in bf.slides_of(at0, run):
        fits = sized(width, depth, tall, sill, lift_at(at))
        why = why or ("" if fits else TOO_LOW)
        for share, lift in fits:
            said = taken(at, width * share, depth * share)
            if not said:
                return placed(at, share, lift)
            why = why or said
    lift = lift_at(at0)(width, depth)
    row["moved"] = "%s: %s" % (bf.NO_SPOT, why)
    said = bf.ground_of(ground, wet, out, along, floor, {"width": width, "depth": depth, "along": at0})
    if said:
        row["no_ground"] = said
    return placed(at0, 1.0, lift if np.isfinite(lift) else 0.0)

from __future__ import annotations

import dataclasses
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ROWS_PATH = ROOT / "data" / "house_kit" / "street_rows.json"
PLANS_PATH = ROOT / "data" / "house_kit" / "street_row_houses.json"

SET_BACK = 0.28
THICK = 0.5
PARTY = 0.2
RECESS = 0.30
SLAB = 0.12
FOOT = -0.35
PIER = (0.04, 0.32)
PLINTH, COURSE = 0.72, 0.84
FASCIA, BAND = 0.18, 0.30
EAVE_IN = 0.04
VERGE = 0.10

PLASTER = ("even_plaster", "c7cfcf")
STONE = ("white_stone", "")
BASE = ("pale_ashlar", "")
SHINGLE = ("weathered_shingle", "c6eaca")
GREEN = ("patina_wood", "528082")
TRIM = ("carved_wood", "e2ebec")
DARK = ("patina_wood", "4d5148")
BOARDS = (("oak", "896849"), ("oak", "98785a"))
STRAP = ("oak", "60503d")

LEAVES = (
    ((0.0, 0.0), (-0.24, 0.16), (-0.40, 0.31), (-0.46, 0.50), (-0.26, 0.45), (-0.09, 0.25)),
    ((0.0, 0.0), (-0.10, 0.27), (-0.10, 0.52), (0.0, 0.82), (0.10, 0.52), (0.10, 0.27)),
    ((0.0, 0.0), (0.09, 0.25), (0.26, 0.45), (0.46, 0.50), (0.40, 0.31), (0.24, 0.16)),
)


@dataclasses.dataclass(frozen=True)
class Light:
    at: float
    base: float
    scale: float

    @property
    def wide(self) -> float:
        return min(round(1.2 * self.scale, 3), 1.56)

    @property
    def tall(self) -> float:
        return max(round(2.3 * self.scale, 3), 2.2)

    @property
    def sill(self) -> tuple[float, float]:
        return self.at - 0.72 * self.scale, self.at + 0.72 * self.scale


@dataclasses.dataclass(frozen=True)
class Shutter:
    at: float
    wide: float = 3.80
    low: float = 1.12
    high: float = 3.18
    leaf: float = 1.77
    boards: tuple[float, float] = (1.20, 3.00)
    straps: tuple[tuple[float, float], ...] = ((1.46, 1.58), (2.60, 2.72))


@dataclasses.dataclass(frozen=True)
class Fan:
    at: float
    foot: float
    scale: float


@dataclasses.dataclass(frozen=True)
class Ledge:
    low: float
    high: float
    foot: float
    top: float


@dataclasses.dataclass(frozen=True)
class House:
    name: str
    wide: float
    eave: float
    rise: float
    front: tuple = ()
    gable: tuple = ()

    @property
    def ridge(self) -> float:
        return round(self.eave + self.rise, 3)


WORKSHOP_LIGHT = Light(5.62, 1.14, 0.95)
LEFT_BAY = (PIER[1] + WORKSHOP_LIGHT.at - WORKSHOP_LIGHT.wide / 2) / 2

ROWS = {
    "well_passage": (
        House("atelier", 8.0, 4.15, 0.95, front=(Light(2.45, 1.14, 1.0), Fan(4.0, 2.12, 0.9), Light(5.55, 1.14, 1.0)),
              gable=(Shutter(0.0, wide=1.32, leaf=0.54),)),
        House("lodging", 8.0, 4.15, 0.95, front=(Light(1.95, 1.22, 1.05), Light(3.35, 1.22, 1.05), Light(6.10, 1.22, 1.05)),
              gable=(Light(0.0, 1.14, 0.95),)),
    ),
    "guild_wing": (
        House("hall", 10.6608, 4.55, 2.35, front=(Light(2.50, 1.16, 1.30), Fan(5.33, 2.42, 1.36), Light(8.16, 1.16, 1.30)),
              gable=(Light(-0.88, 1.24, 1.14), Light(0.88, 1.24, 1.14))),
    ),
    "village_cottage": (
        House("cottage", 8.0, 3.75, 1.65, front=(Light(1.70, 1.0, 0.95), Light(3.0, 1.0, 0.95), Light(6.08, 1.0, 1.0)),
              gable=(Light(0.0, 1.0, 0.95),)),
    ),
    "crab_alley": (
        House("workshop", 7.0, 4.15, 2.4, front=(Shutter(LEFT_BAY), WORKSHOP_LIGHT), gable=(Shutter(0.0),)),
        House("house", 8.0, 4.55, 2.2, front=(Light(1.80, 1.30, 1.05), Light(3.20, 1.30, 1.05), Light(5.48, 1.30, 1.05), Fan(6.82, 2.26, 1.0))),
        House("merchant", 9.0, 5.20, 2.6, front=(Light(2.20, 1.24, 1.31), Light(4.50, 1.24, 1.31), Light(6.80, 1.24, 1.31), Ledge(1.06, 7.96, 0.90, 1.08), Fan(4.50, 4.44, 0.52)),
              gable=(Light(-0.89, 1.24, 1.31), Light(0.89, 1.24, 1.31), Ledge(-2.03, 2.03, 0.90, 1.08))),
    ),
}


@dataclasses.dataclass(frozen=True)
class Face:
    yaw: float
    line: float
    start: float = 0.0

    def at(self, along: float, y: float, out: float) -> list[float]:
        a, o = self.start + along, self.line + out
        turn = math.radians(self.yaw)
        return [a * round(math.cos(turn)) + o * round(math.sin(turn)), y, o * round(math.cos(turn)) - a * round(math.sin(turn))]


def tidy(values) -> list[float]:
    return [round(float(v), 4) + 0.0 for v in values]


class Plan:
    def __init__(self, house: House) -> None:
        self.house = house
        self.rows: list[dict] = []

    def row(self, key: str, part: str, look: tuple[str, str], layer: str, **more) -> None:
        made = {"key": key, "part": part, "role": "exterior" if layer == "walls" else "cutaway", "layer": layer, "material": look[0]}
        if look[1]:
            made["colour"] = look[1]
        if layer == "walls":
            made["ground"] = True
        self.rows.append({**made, **more, "pitch": 0.0})

    def box(self, key: str, part: str, look: tuple[str, str], face: Face, along: tuple, up: tuple, out: tuple, layer: str = "walls") -> None:
        middle, size = zip(*(((a + b) / 2, b - a) for a, b in (along, up, out)), strict=True)
        self.row(key, part, look, layer, shape="box", origin=tidy(face.at(*middle)), size=tidy(size), yaw=face.yaw)

    def prism(self, key: str, part: str, look: tuple[str, str], one: list, other: list, layer: str = "roof", top: tuple[float, float] | None = None) -> None:
        points = [*one, *other]
        low = [min(p[i] for p in points) for i in range(3)]
        high = [max(p[i] for p in points) for i in range(3)]
        middle = [(a + b) / 2 for a, b in zip(low, high, strict=True)]
        count = len(one)
        faces = [list(range(count)), list(range(count, 2 * count)), *([i, (i + 1) % count, count + (i + 1) % count, count + i] for i in range(count))]
        more = {"fall": {"eave": round(top[0] - middle[1], 4), "ridge": round(top[1] - middle[1], 4), "run": 0.0}} if top else {}
        self.row(key, part, look, layer, shape="hull", origin=tidy(middle), size=tidy(b - a for a, b in zip(low, high, strict=True)), yaw=0.0,
                 points=[tidy(v - m for v, m in zip(p, middle, strict=True)) for p in points], faces=faces, **more)

    def wall(self, name: str, face: Face, along: tuple[float, float], low: float, high: float, thick: float, opening: Shutter | None) -> None:
        out = (-SET_BACK - thick, -SET_BACK)
        if opening is None:
            self.box(f"{name}/wall", "base_course", PLASTER, face, along, (low, high), out)
            return
        left, right = opening.at - opening.wide / 2, opening.at + opening.wide / 2
        for key, across, up in (("left", (along[0], left), (low, high)), ("right", (right, along[1]), (low, high)),
                                ("under", (left, right), (low, opening.low)), ("over", (left, right), (opening.high, high))):
            self.box(f"{name}/wall-{key}", "base_course", PLASTER, face, across, up, out)

    def shutter(self, name: str, face: Face, it: Shutter) -> None:
        back = -SET_BACK - RECESS
        left, right = it.at - it.wide / 2, it.at + it.wide / 2
        low, high = it.boards
        self.box(f"{name}/shutter-back", "shutter_back", DARK, face, (left, right), (it.low, it.high), (-SET_BACK - THICK, back - 0.06))
        for key, across, up in (("left", (left, it.at - it.leaf), (it.low, it.high)), ("right", (it.at + it.leaf, right), (it.low, it.high)),
                                ("foot", (it.at - it.leaf, it.at + it.leaf), (it.low, low)), ("head", (it.at - it.leaf, it.at + it.leaf), (high, it.high))):
            self.box(f"{name}/shutter-frame-{key}", "shutter_frame", DARK, face, across, up, (back - 0.06, back + 0.05))
        each = 2 * it.leaf / 12
        for i in range(12):
            start = it.at - it.leaf + i * each
            meet = (0.01 if i == 6 else 0.0, 0.01 if i == 5 else 0.0)
            self.box(f"{name}/shutter-board-{i}", "shutter_board", BOARDS[1 - i % 2], face, (start + meet[0], start + each - meet[1]), up=(low, high), out=(back - 0.06, back))
        for i, up in enumerate(it.straps):
            for lean in (-1, 1):
                across = sorted((it.at + lean * 0.04, it.at + lean * (it.leaf - 0.03)))
                self.box(f"{name}/shutter-strap-{i}{'l' if lean < 0 else 'r'}", "shutter_strap", STRAP, face, tuple(across), up, (back, back + 0.03))
        self.box(f"{name}/shutter-sill", "window_sill", STONE, face, (left - 0.12, right + 0.12), (0.94, it.low), (back, -0.02))
        self.box(f"{name}/shutter-lintel", "window_hood", STONE, face, (left - 0.04, right + 0.04), (it.high, it.high + 0.16), (-SET_BACK - 0.02, -0.10))

    def fan(self, name: str, face: Face, it: Fan) -> None:
        for i, leaf in enumerate(LEAVES):
            middle = [sum(p[k] for p in leaf) / len(leaf) for k in (0, 1)]
            raised = [[m + 0.62 * (p[k] - m) for k, m in enumerate(middle)] for p in leaf]
            one, other = ([face.at(it.at + x * it.scale, it.foot + y * it.scale, -SET_BACK + out) for x, y in ring] for ring, out in ((leaf, -0.02), (raised, 0.06)))
            self.prism(f"{name}/leaf-{i}", "leaf_fan", GREEN, one, other, "walls")

    def furnish(self, name: str, face: Face, things: tuple) -> None:
        lights = sorted((t for t in things if isinstance(t, Light)), key=lambda t: t.at)
        for i, it in enumerate(lights):
            self.row(f"{name}/light-{i}", "gable_light", TRIM, "walls", shape="box", origin=tidy(face.at(it.at, it.base + it.tall / 2, -SET_BACK + 0.05)),
                     size=[it.wide, it.tall, 0.35], yaw=face.yaw)
        sills: list[list[float]] = []
        for it in lights:
            low, high = it.sill
            if sills and low < sills[-1][1]:
                sills[-1][1] = high
            else:
                sills.append([low, high, it.base - 0.12 * it.scale, it.base])
        for i, (low, high, foot, top) in enumerate(sills):
            self.box(f"{name}/sill-{i}", "window_sill", STONE, face, (low, high), (foot, top), (-SET_BACK - 0.02, -0.01))
        for it in things:
            if isinstance(it, Shutter):
                self.shutter(name, face, it)
            elif isinstance(it, Fan):
                self.fan(name, face, it)
            elif isinstance(it, Ledge):
                self.box(f"{name}/ledge", "window_sill", STONE, face, (it.low, it.high), (it.foot, it.top), (-SET_BACK - 0.02, -0.04))


def shutter_in(things: tuple) -> Shutter | None:
    return next((t for t in things if isinstance(t, Shutter)), None)


def house_plan(house: House, start: float, half: tuple[float, float], ends: tuple[bool, bool], steps: tuple[float, float]) -> dict:
    plan = Plan(house)
    stop, deep = start + house.wide, half[1]
    eave, ridge = house.eave, house.ridge
    body = start + (SET_BACK if ends[0] else 0.0), stop - (SET_BACK if ends[1] else 0.0)
    inner = deep - SET_BACK - THICK

    def slope(z: float) -> float:
        return ridge - house.rise * abs(z) / deep

    south, north = Face(0.0, deep, start), Face(180.0, deep, -stop)
    along = body[0] - start, body[1] - start
    for name, face, run, things in (("south", south, along, house.front), ("north", north, (house.wide - along[1], house.wide - along[0]), ())):
        plan.wall(name, face, run, FOOT, eave, THICK, shutter_in(things))
        turned = ends if name == "south" else ends[::-1]
        across = 0.16 if turned[0] else 0.0, house.wide - (0.16 if turned[1] else 0.0)
        plan.box(f"{name}/plinth", "house_plinth", BASE, face, across, (FOOT, PLINTH), (-SET_BACK - 0.1, -0.16))
        across = 0.10 if turned[0] else 0.0, house.wide - (0.10 if turned[1] else 0.0)
        plan.box(f"{name}/course", "house_course", STONE, face, across, (PLINTH, COURSE), (-SET_BACK - 0.1, -0.10))
        for key, pier in (("left", PIER), ("right", (house.wide - PIER[1], house.wide - PIER[0]))):
            plan.box(f"{name}/pier-{key}", "house_pier", STONE, face, pier, (FOOT, eave - BAND), (-PIER[1], -PIER[0]))
        plan.box(f"{name}/fascia", "house_fascia", STONE, face, (0.0, house.wide), (eave - FASCIA, eave), (-SET_BACK, 0.0))
        plan.box(f"{name}/band", "house_band", TRIM, face, (0.0, house.wide), (eave - BAND, eave - FASCIA), (-SET_BACK, -0.02))
        plan.furnish(name, face, things)

    for name, face, end, higher in (("west", Face(270.0, -start), ends[0], steps[0] > 0), ("east", Face(90.0, stop), ends[1], steps[1] > 0)):
        toward = -1.0 if name == "west" else 1.0
        outer = start if name == "west" else stop
        if end:
            plan.wall(name, face, (-inner, inner), FOOT, eave, THICK, shutter_in(house.gable))
            plan.box(f"{name}/plinth", "house_plinth", BASE, face, (SET_BACK - deep, deep - SET_BACK), (FOOT, PLINTH), (-SET_BACK - 0.1, -0.16))
            plan.box(f"{name}/course", "house_course", STONE, face, (SET_BACK - deep, deep - SET_BACK), (PLINTH, COURSE), (-SET_BACK - 0.1, -0.10))
            plan.furnish(name, face, house.gable)
        else:
            plan.box(f"{name}/party", "base_course", PLASTER, face, (-inner, inner), (FOOT, eave), (-PARTY, 0.0))
        near, far = (outer - toward * d for d in ((SET_BACK, SET_BACK + THICK) if end else (0.0, PARTY)))
        shoulder = deep - SET_BACK
        ring = [(-shoulder, eave), (-shoulder, slope(shoulder) - SLAB + 0.04), (0.0, ridge - SLAB + 0.04), (shoulder, slope(shoulder) - SLAB + 0.04), (shoulder, eave)]
        plan.prism(f"gable/{name}", "gable", PLASTER, [[near, y, z] for z, y in ring], [[far, y, z] for z, y in ring])
        if end or higher:
            board = (outer, outer - toward * VERGE) if end else (outer + toward * 0.04, outer - toward * 0.06)
            for side, lean in (("south", 1.0), ("north", -1.0)):
                edge = [(lean * deep, slope(deep) - 0.20), (lean * deep, slope(deep) + 0.03), (0.0, ridge + 0.03), (0.0, ridge - 0.20)]
                plan.prism(f"verge/{name}-{side}", "verge_board", GREEN, *([[x, y, z] for z, y in edge] for x in board))

    west = start + (VERGE / 2 if ends[0] else 0.0 if steps[0] >= 0 else -0.04)
    east = stop - (VERGE / 2 if ends[1] else 0.0 if steps[1] >= 0 else -0.04)
    for side, lean in (("south", 1.0), ("north", -1.0)):
        foot = deep - EAVE_IN
        cut = [(lean * foot, slope(foot) - SLAB), (lean * foot, slope(foot)), (0.0, ridge), (0.0, ridge - SLAB)]
        plan.prism(f"roof/{side}-0-0", "roof_plane", SHINGLE, *([[x, y, z] for z, y in cut] for x in (west, east)), top=(eave, ridge))
    cap = [(z, slope(z) + up) for z, up in ((-0.22, -0.01), (-0.22, 0.05))] + [(-0.06, ridge + 0.08), (0.06, ridge + 0.08)] + [(z, slope(z) + up) for z, up in ((0.22, 0.05), (0.22, -0.01))]
    plan.prism("ridge/0", "ridge_cap", GREEN, *([[x, y, z] for z, y in cap] for x in (start, stop)))
    return {"name": house.name, "family": "elven", "span": tidy((start, stop)), "eave": eave, "ridge": ridge, "placements": plan.rows}


def row_plans(name: str, table: dict) -> list[dict]:
    west, south, east, north = table[name]["footprint"]
    houses = ROWS[name]
    turn = {"south": 0, "east": 90, "west": 270}[table[name].get("front", "south")]
    half = (east - west) / 2, (north - south) / 2
    if turn:
        half = half[::-1]
    if abs(sum(house.wide for house in houses) - 2 * half[0]) > 1e-6:
        raise ValueError(f"the houses of {name} do not fill its footprint")
    made, at = [], -half[0]
    for i, house in enumerate(houses):
        ends = i == 0, i == len(houses) - 1
        steps = (0 if ends[0] else house.ridge - houses[i - 1].ridge, 0 if ends[1] else house.ridge - houses[i + 1].ridge)
        plan = house_plan(house, at, half, ends, steps)
        if turn:
            plan["axis"] = 1
            if turn == 270:
                plan["span"] = tidy(-v for v in reversed(plan["span"]))
            rotation = Face(turn, 0)
            for piece in plan["placements"]:
                piece["origin"] = tidy(rotation.at(*piece["origin"]))
                piece["yaw"] = (piece["yaw"] + turn) % 360
        made.append(plan)
        at += house.wide
    return made


def rows() -> dict:
    return json.loads(ROWS_PATH.read_text(encoding="utf-8"))


def plans() -> dict:
    table = rows()
    return {name: row_plans(name, table) for name in table}


def main() -> None:
    PLANS_PATH.write_text(json.dumps(plans(), separators=(",", ":")) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()

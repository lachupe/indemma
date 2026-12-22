from __future__ import annotations

import functools
import math
import random
from dataclasses import dataclass, field, replace
from fractions import Fraction

from tools.house_lab import checks, plan
from tools.house_lab import hull as H
from tools.house_lab.climb import Climb
from tools.house_lab import parts as P
from tools.house_lab.footprint import Opening, Shared, room
from tools.house_lab.vary import STEP, Variation, vary
from tools.house_lab.wall_fit import aperture, fit_run

LANE_WIDTH = P.q(8)
ALLEY_WIDTH = P.q(4)
WIDE_WIDTH = P.q(16)
CROSS_WIDTH = P.q(8)
SQUARE_SIDE = P.q(48)
NARROW_WIDTH = P.LEVEL / 2
REACH_STEP = P.q("0.25")
HEADINGS = (0, 90, 180, 270)
ROOF_ROLES = ("roof_plane", "gable", "ridge")
TOUCH = plan.TOUCH
FLUSH_SLACK = 10.0 * TOUCH


@dataclass(frozen=True)
class Street:
    key: str
    kind: str
    x0: Fraction
    z0: Fraction
    x1: Fraction
    z1: Fraction
    slope: Fraction = P.q(0)

    def rect(self) -> tuple[float, float, float, float]:
        return float(self.x0), float(self.z0), float(self.x1), float(self.z1)


@dataclass(frozen=True)
class House:
    key: str
    about: str
    street: str
    at: tuple[Fraction, Fraction]
    role: str
    base: str
    size_class: str
    fixture: plan.Fixture | None
    design: str = ""
    allow: Fraction | None = None
    scale: Fraction = P.q(1)
    rows: tuple[str, ...] = ()
    hidden: tuple[str, ...] = ()
    footprint: tuple[Fraction, Fraction] = (P.q(0), P.q(0))
    thin: tuple[tuple[str, Fraction], ...] = ()
    variation: Variation = Variation()
    plain: plan.Fixture | None = None

    def extent(self) -> tuple[float, float, float, float]:
        w, d = self.footprint
        return float(self.at[0]), float(self.at[1]), float(self.at[0] + w), float(self.at[1] + d)

    def storeys(self) -> list[int]:
        return sorted({r.storey for r in self.fixture.rooms}) if self.fixture else []

    def real_storeys(self) -> list[int]:
        return sorted({r.storey for r in self.fixture.rooms if not r.decorative}) if self.fixture else []


@dataclass(frozen=True)
class Gap:
    kind: str
    width: Fraction
    street: str = ""


@dataclass(frozen=True)
class Frontage:
    key: str
    street: str
    members: tuple[str | Gap, ...]


@dataclass(frozen=True)
class Split:
    key: str
    exit: str
    family: str
    span: Fraction
    plots: tuple[str, ...]
    real: str


@dataclass(frozen=True)
class Ring:
    key: str
    kind: str
    rect: tuple[Fraction, Fraction, Fraction, Fraction]
    gates: tuple[tuple[Fraction, Fraction], ...]
    thick: Fraction
    rows: tuple[str, ...] = ()


@dataclass(frozen=True)
class Prop:
    key: str
    kind: str
    x: Fraction
    z: Fraction
    radius: Fraction


@dataclass(frozen=True)
class Town:
    streets: tuple[Street, ...]
    houses: tuple[House, ...]
    rings: tuple[Ring, ...]
    props: tuple[Prop, ...]
    camp: tuple[Fraction, Fraction, Fraction, Fraction]
    checklist: dict[str, tuple[str, ...]] = field(default_factory=dict)
    frontages: tuple[Frontage, ...] = ()
    splits: tuple[Split, ...] = ()


def _w(room_key: str, side: str, at, kind: str = "window", span=4, source: str = "", hinge: str = "low") -> Opening:
    return Opening(room_key, side, P.q(at), kind, P.q(span), source or f"{kind}:{room_key}-{side}-{at}", hinge)


def _fixture(key: str, about: str, rooms, shared, openings, size, roof="x", **extra) -> plan.Fixture:
    w, d = size
    return plan.Fixture(key, about, rooms=tuple(rooms), shared=tuple(shared), openings=tuple(openings),
                        size=(P.q(w), P.q(d)), roof=roof, pivot=(P.q(w) / 2, P.q(d)), tags=("town",), **extra)


def _design(prefix: str, scale: str) -> plan.Fixture:
    if scale == "full":
        rooms = (room("front", 0, 32, 16, 48), room("mid", 0, 16, 16, 32), room("back", 0, 0, 16, 16),
                 room("top", 0, 32, 16, 48, 1, decorative=True))
        shared = (Shared("mid", "front", "door", P.q(8), source="way:front-mid"),
                  Shared("back", "mid", "door", P.q(8), source="way:mid-back"))
        openings = (_w("front", "south", 8, "door", source="way:street"), _w("front", "east", 40, source="window:east"),
                    _w("top", "south", 8, source="window:upper"))
        return _fixture(f"{prefix}", "the guild design: 3 rooms deep, one decorative upper storey", rooms, shared, openings, (16, 48),
                        roof="z")
    rooms = (room("front", 0, 16, 8, 32), room("back", 0, 0, 8, 16))
    shared = (Shared("back", "front", "door", P.q(4), source="way:front-back"),)
    openings = (_w("front", "south", 4, "door", source="way:street"),)
    return _fixture(f"{prefix}", "the guild design at half width, 2 rooms", rooms, shared, openings, (8, 32), roof="z")


def _h1() -> plan.Fixture:
    return _fixture("h1", "small stone house, door offset at 11, one front window", (room("h1", 0, 0, 16, 16),), (),
                    (_w("h1", "south", 11, "door", source="way:lane"), _w("h1", "south", 4, source="window:front")), (16, 16),
                    roof="z")


def _h2() -> plan.Fixture:
    rooms = (room("h2", 0, 0, 16, 16), room("h2-up", 0, 0, 16, 16, 1), room("h2-jet", 0, 0, 16, 16, 2, decorative=True))
    openings = (_w("h2", "south", 8, "door", source="way:lane"), _w("h2", "north", 8, source="window:ground"),
                _w("h2-up", "south", 4, source="window:upper-1"), _w("h2-up", "south", 12, source="window:upper-2"),
                _w("h2-jet", "south", 8, source="window:jetty"))
    return _fixture("h2", "tall stone house: a real upper storey up a straight stair, and a decorative jettied one", rooms, (),
                    openings, (16, 16), roof="z", climbs=(Climb("stair", "h2", "h2-up", (P.q(2), P.q(4)), 90),))


def _h3() -> plan.Fixture:
    rooms = (room("h3-front", 0, 16, 8, 32), room("h3-back", 0, 0, 8, 16))
    shared = (Shared("h3-back", "h3-front", "door", P.q(4), source="way:h3-front-back"),)
    openings = (_w("h3-front", "south", 4, "door", source="way:lane"),)
    return _fixture("h3", "squeezed miniature at 0.5: two rooms, timber on a plinth", rooms, shared, openings, (8, 32), roof="z")


def _h4() -> plan.Fixture:
    rooms = (room("h4", 0, 0, 8, 16),)
    openings = (_w("h4", "south", 4, "door", source="way:lane"), _w("h4", "east", 12, "door", source="way:alley (secret)"))
    return _fixture("h4", "squeezed world house 0.5 x 1 cell with a secret way to the alley", rooms,
                    (), openings, (8, 16), roof="z")


def _h5() -> plan.Fixture:
    rooms = (room("h5-front", 0, 16, 16, 32), room("h5-back", 0, 0, 16, 16), room("h5-up", 0, 0, 16, 32, 1, decorative=True))
    shared = (Shared("h5-back", "h5-front", "door", P.q(8), source="way:h5-front-back"),)
    openings = (_w("h5-front", "south", 8, "door", source="way:lane"), _w("h5-back", "west", 8, "door", source="way:alley"),
                _w("h5-front", "east", 24, source="window:front"), _w("h5-back", "east", 8, source="window:back"),
                _w("h5-up", "south", 8, source="window:upper-lane"))
    return _fixture("h5", "two doors: front to the lane, back to the alley; a decorative upper storey", rooms, shared, openings,
                    (16, 32), roof="z")


def _h6() -> plan.Fixture:
    rooms = (room("h6-w", 0, 0, 16, 16), room("h6-e", 16, 0, 32, 16), room("h6-cellar", 16, 0, 32, 16, -1),
             room("h6-w-up", 0, 0, 16, 16, 1), room("h6-e-up", 16, 0, 32, 16, 1),
             room("h6-top", 0, 0, 32, 16, 2, decorative=True))
    shared = (Shared("h6-w", "h6-e", "door", P.q(8), source="way:h6-w-e"),
              Shared("h6-w-up", "h6-e-up", "door", P.q(8), source="way:h6-w-up-e-up"))
    openings = (_w("h6-w", "south", 8, "door", source="way:wide"), _w("h6-e", "south", 24, source="window:ground-e"),
                _w("h6-w-up", "south", 4, source="window:upper-w"), _w("h6-e-up", "south", 28, source="window:upper-e"),
                _w("h6-e-up", "east", 8, source="window:upper-side"), _w("h6-top", "south", 16, source="window:attic"))
    climbs = (Climb("stair", "h6-w", "h6-w-up", (P.q(2), P.q(4)), 90), Climb("ladder", "h6-e", "h6-e-up", (P.q(30), P.q(4)), 90),
              Climb("trapdoor", "h6-cellar", "h6-e", (P.q(30), P.q(10)), 90))
    return _fixture("h6", "big stone house, 2x1 cells, a real upper storey up a stair and a ladder, a cellar under a trapdoor "
                    "and a decorative top", rooms, shared, openings, (32, 16), roof="x", chimney=(P.q(24), P.q(6)), climbs=climbs)


def _h8() -> plan.Fixture:
    return _fixture("h8", "stable: one tall room, a 4.4 span gate", (room("h8", 0, 0, 16, 16),), (),
                    (_w("h8", "south", 8, "door", span="4.4", source="way:stable gate"),), (16, 16), roof="x")


def _h9() -> plan.Fixture:
    rooms = (room("h9", 0, 0, 16, 16), room("h9-up", 0, 0, 16, 16, 1, decorative=True))
    openings = (_w("h9", "east", 4, "door", source="way:cross street corner"), _w("h9", "south", 8, source="window:lane"),
                _w("h9", "east", 12, source="window:cross"),
                _w("h9-up", "south", 8, source="window:upper-lane"), _w("h9-up", "east", 12, source="window:upper-cross"))
    return _fixture("h9", "corner house of the lane and the cross street: door on the corner face, two fronts", rooms, (),
                    openings, (16, 16), roof="x")


def _short() -> plan.Fixture:
    return _fixture("short", "6.6 wide timber room: a door on the short wall", (room("short", 0, 0, "6.6", 16),), (),
                    (_w("short", "south", "3.3", "door", source="way:wide"),), ("6.6", 16), roof="z")


def _h13() -> plan.Fixture:
    return _fixture("h13", "stone house dug into the rise: level threshold", (room("h13", 0, 0, 16, 16),), (),
                    (_w("h13", "south", 8, "door", source="way:slope"),), (16, 16), roof="x", slope=P.q("0.12"))


def _h14() -> plan.Fixture:
    rooms = plan.terrace((room("h14-low", 0, 0, 16, 16), room("h14-high", 16, 0, 32, 16),
                          room("h14-up", 0, 0, 32, 16, 1, decorative=True)), P.q("0.12"))
    shared = (Shared("h14-low", "h14-high", "door", P.q(8), source="way:h14-low-high"),)
    openings = (_w("h14-low", "south", 8, "door", source="way:slope"), _w("h14-up", "south", 8, source="window:upper-1"),
                _w("h14-up", "south", 24, source="window:upper-2"))
    return _fixture("h14", "stone house split in two levels up the slope, steps between, low door", rooms, shared, openings, (32, 16),
                    roof="x", slope=P.q("0.12"))


def _h16() -> plan.Fixture:
    rooms = (room("h16", 0, 0, 16, 16), room("h16-cellar", 8, 0, 16, 8, -1), room("h16-up", 0, 0, 16, 16, 1, decorative=True))
    openings = (_w("h16", "south", 8, "door", source="way:lane"), _w("h16", "west", 8, source="window:side"),
                _w("h16-up", "south", 8, source="window:upper"))
    return _fixture("h16", "timber house raised a third of a storey over a small half-sunk stone cellar, steps up to the door",
                    rooms, (), openings, (16, 16), roof="x", raised=P.LEVEL / 3,
                    climbs=(Climb("turning", "h16-cellar", "h16", (P.q(10), P.q("1.3")), 90),))


def _khuzur() -> plan.Fixture:
    rooms = (room("k-west", 0, 0, 16, 16), room("k-east", 16, 0, 32, 16))
    shared = (Shared("k-west", "k-east", "open", source="the walls torn down: one hall"),)
    openings = (_w("k-west", "north", 8, "door", source="way:camp (hidden door north)"),)
    return _fixture("khuzur", "the Huge Wooden Building copy: two INDOORS rooms, hidden door north to the camp", rooms, shared,
                    openings, (32, 16), roof="x")


def _h15() -> plan.Fixture:
    rooms = (room("h15-nw", 0, 0, 16, 16), room("h15-n", 16, 0, 32, 16), room("h15-ne", 32, 0, 48, 16),
             room("h15-sw", 0, 16, 16, 32), room("h15-s", 16, 16, 32, 32), room("h15-se", 32, 16, 48, 32),
             room("h15-up-w", 0, 0, 16, 32, 1), room("h15-up-m", 16, 0, 32, 32, 1), room("h15-up-e", 32, 0, 48, 32, 1))
    shared = (Shared("h15-nw", "h15-n", "partition", source="a solid partition"),
              Shared("h15-n", "h15-ne", "open", source="an open passage"),
              Shared("h15-sw", "h15-s", "door", P.q(24), swing_into="h15-s", source="way:h15-sw-s (hinged leaf)"),
              Shared("h15-s", "h15-se", "partition", source="a solid partition"),
              Shared("h15-nw", "h15-sw", "door", P.q(8), swing_into="h15-sw", source="way:h15-nw-sw"),
              Shared("h15-n", "h15-s", "door", P.q(24), swing_into="h15-n", source="way:h15-n-s"),
              Shared("h15-ne", "h15-se", "door", P.q(40), swing_into="h15-ne", source="way:h15-ne-se"),
              Shared("h15-up-w", "h15-up-m", "door", P.q(8), swing_into="h15-up-m", source="way:h15-up-w-m"),
              Shared("h15-up-m", "h15-up-e", "open", source="an open passage upstairs"))
    openings = (_w("h15-s", "south", 24, "door", source="way:lane"), _w("h15-sw", "south", 8, source="window:ground-sw"),
                _w("h15-se", "south", 40, source="window:ground-se"), _w("h15-nw", "north", 8, source="window:ground-nw"),
                _w("h15-n", "north", 24, source="window:ground-n"), _w("h15-ne", "north", 40, source="window:ground-ne"),
                _w("h15-up-w", "south", 8, source="window:up-w"), _w("h15-up-m", "south", 24, source="window:up-m"),
                _w("h15-up-e", "south", 40, source="window:up-e"), _w("h15-up-m", "north", 24, source="window:up-m-north"))
    return _fixture("h15", "inside rooms over two storeys: a solid partition, an open passage, a hinged doorway, T posts where a "
                    "partition meets the outer wall, a cross where four rooms meet, a turning stair", rooms, shared, openings, (48, 32),
                    roof="x", climbs=(Climb("turning", "h15-s", "h15-up-m", (P.q(18), P.q("17.5")), 90),))


def _dwarf_hall() -> plan.Fixture:
    cells = (("nw", 0, 0), ("n", 16, 0), ("ne", 32, 0), ("sw", 0, 16), ("s", 16, 16), ("se", 32, 16))
    rooms = tuple(room(f"dh-{k}", x, z + 0, x + 16, z + 16, hall="great-hall") for k, x, z in cells) + (
        room("dh-chamber", 48, 0, 64, 16),)
    pairs = (("nw", "n"), ("n", "ne"), ("sw", "s"), ("s", "se"), ("nw", "sw"), ("n", "s"), ("ne", "se"))
    shared = tuple(Shared(f"dh-{a}", f"dh-{b}", "open", source=f"the hall's cells {a} and {b} are one space") for a, b in pairs)
    shared += (Shared("dh-chamber", "dh-ne", "door", P.q(8), swing_into="dh-chamber", source="way:hall-chamber (stone doorway)"),)
    openings = (_w("dh-s", "south", 24, "door", source="way:the hall's portal"),)
    return _fixture("dwarf-hall", "a dwarven hall under rock: rock-backed walls, a deep stone portal, piers, two free columns, one "
                    "floor and one vaulted ceiling, a lesser chamber through a stone doorway", rooms, shared, openings, (64, 32),
                    roof="", family="dwarven", setting="rock")


def _hall(key: str, about: str, cols: int, rows: int, levels: int, columns: str, chamber: bool) -> plan.Fixture:
    cells = [(c, r) for r in range(rows) for c in range(cols)]
    name = f"{key}-hall"
    rooms = tuple(room(f"{key}-{c}{r}", 16 * c, 16 * r, 16 * c + 16, 16 * r + 16, hall=name, levels=levels, columns=columns)
                  for c, r in cells)
    shared = tuple(Shared(f"{key}-{a}{b}", f"{key}-{c}{d}", "open", source="one hall")
                   for a, b in cells for c, d in cells if (c, d) in ((a + 1, b), (a, b + 1)))
    openings = (_w(f"{key}-{cols // 2}{rows - 1}", "south", 16 * (cols // 2) + 8, "door", source="way:the hall's portal"),)
    if chamber:
        rooms += (room(f"{key}-chamber", 16 * cols, 16 * rows - 16, 16 * cols + 16, 16 * rows),)
        shared += (Shared(f"{key}-chamber", f"{key}-{cols - 1}{rows - 1}", "door", P.q(16 * rows - 8), swing_into=f"{key}-chamber",
                          source="way:hall-chamber (stone doorway)"),)
    return _fixture(key, about, rooms, shared, openings, (16 * cols + (16 if chamber else 0), 16 * rows), roof="",
                    family="dwarven", setting="rock")


def _dwarf_great() -> plan.Fixture:
    return _hall("dwarf-great", "a great dwarven hall: 4x3 cells, three storeys high, stone-tree columns branching into the "
                 "vault, a lesser chamber one storey high beside it", 4, 3, 3, "tree", True)


def _dwarf_high() -> plan.Fixture:
    return _hall("dwarf-high", "a high dwarven hall: 3x2 cells, two storeys high, round columns with base and capital",
                 3, 2, 2, "round", False)


def _dwarf_fluted() -> plan.Fixture:
    return _hall("dwarf-fluted", "a long dwarven hall: 4x2 cells, one storey, fluted columns", 4, 2, 1, "fluted", False)


def _colonnade_hall() -> plan.Fixture:
    rooms = tuple(room(f"ch-{c}{r}", 16 * c, 16 + 16 * r, 16 * c + 16, 32 + 16 * r, hall="ch-hall", columns="fluted")
                  for r in range(3) for c in range(4)) + (room("ch-chamber", 0, 0, 16, 16),)
    cells = [(c, r) for r in range(3) for c in range(4)]
    shared = tuple(Shared(f"ch-{a}{b}", f"ch-{c}{d}", "open", source="one colonnaded hall")
                   for a, b in cells for c, d in cells if (c, d) in ((a + 1, b), (a, b + 1)))
    shared += (Shared("ch-chamber", "ch-00", "door", P.q(8), swing_into="ch-chamber", source="way:hall-chamber (stone doorway)"),)
    openings = (_w("ch-01", "west", 40, "door", source="way:the hall's portal"),)
    return _fixture("colonnade-hall", "a colonnaded dwarven hall: two rows of fluted columns free of the cell grid make a nave "
                    "and aisles, pilasters on the walls at the same spacing, a mural in every bay between them and a large "
                    "centrepiece facing the portal", rooms, shared, openings, (64, 64), roof="", family="dwarven", setting="rock",
                    colonnades=(plan.Colonnade("ch-hall", P.q("12.8"), P.q(10)),), art="dwarven")


def _split_hall(key: str, about: str, cols: int, rows: int, high: int, columns: str, vault: str, stair: plan.Stair,
                colonnade: plan.Colonnade | None = None, size: tuple[int, int] | None = None) -> plan.Fixture:
    cells = [(c, r) for r in range(rows) for c in range(cols)]
    name = f"{key}-hall"
    rooms = tuple(room(f"{key}-{c}{r}", 16 * c, 16 * r, 16 * c + 16, 16 * r + 16, hall=name, columns=columns,
                       drop=0 if c < high else 4, vault=vault) for c, r in cells)
    shared = tuple(Shared(f"{key}-{a}{b}", f"{key}-{c}{d}", "open", source="one hall on two floors")
                   for a, b in cells for c, d in cells if (c, d) in ((a + 1, b), (a, b + 1)))
    openings = (_w(f"{key}-0{rows // 2}", "west", 16 * (rows // 2) + 8, "door", source="way:the hall's portal"),)
    return _fixture(key, about, rooms, shared, openings, size or (16 * cols, 16 * rows), roof="", family="dwarven",
                    setting="rock", stairs=(stair,), colonnades=(colonnade,) if colonnade else ())


def _moria_nave() -> plan.Fixture:
    return _split_hall("moria-nave", "a dwarven nave on two floors: two rows of square piers carry a stepped corbel vault "
                       "over the whole length, the upper terrace railed along its edge, a grand stair down the middle of "
                       "the nave", 5, 3, 2, "square", "corbel", plan.Stair("moria-nave-11", "moria-nave-21"),
                       plan.Colonnade("moria-nave-hall", P.q("12.8"), P.q(12)))


def _hypostyle_hall() -> plan.Fixture:
    rooms = tuple(room(f"hy-{c}{r}", 16 * c, 16 * r, 16 * c + 16, 16 * r + 16, hall="hy-hall", columns="ringed",
                       vault="cross") for r in range(4) for c in range(4))
    cells = [(c, r) for r in range(4) for c in range(4)]
    shared = tuple(Shared(f"hy-{a}{b}", f"hy-{c}{d}", "open", source="one hypostyle hall")
                   for a, b in cells for c, d in cells if (c, d) in ((a + 1, b), (a, b + 1)))
    openings = (_w("hy-13", "south", 20, "door", source="way:the hall's portal"),)
    return _fixture("hypostyle-hall", "a dwarven hypostyle hall: four rows of ringed columns across the whole hall, a cross "
                    "vault over every bay between them", rooms, shared, openings, (64, 64), roof="", family="dwarven",
                    setting="rock", colonnades=(plan.Colonnade("hy-hall", P.q("12.8"), P.q(8), rows=4),))


def _wall_stair_hall() -> plan.Fixture:
    return _split_hall("wall-stair-hall", "a dwarven hall on two floors: ringed columns hold one cross-vaulted ceiling, a "
                       "railed terrace, a stair on arches along the side wall down to the lower floor", 3, 2, 1, "ringed",
                       "cross", plan.Stair("wall-stair-hall-00", "wall-stair-hall-10", form="wall", base="arch"))


def _mural_house() -> plan.Fixture:
    rooms = (room("mh-west", 0, 0, 16, 16), room("mh-east", 16, 0, 32, 16))
    shared = (Shared("mh-west", "mh-east", "door", P.q(8), swing_into="mh-east", source="way:mh-west-east"),)
    openings = (_w("mh-west", "south", 8, "door", source="way:lane"), _w("mh-east", "south", 24, source="window:front"),
                _w("mh-east", "north", 20, source="window:back"))
    return _fixture("mural-house", "a timber house of two rooms with a picture in every bay between posts and openings, a "
                    "centrepiece facing the door", rooms, shared, openings, (32, 16), roof="x", art="mannish")


def _mural_cave() -> plan.Fixture:
    rooms = (room("mc-cave", 0, 0, 32, 16),)
    openings = (_w("mc-cave", "south", 8, "door", source="way:the cave mouth"),)
    return _fixture("mural-cave", "a dwarven rock room: painted bays a set width apart between the mouth and the corners", rooms, (),
                    openings, (32, 16), roof="", family="dwarven", setting="rock", art="dwarven")


def _cells(key: str, x0: int, cols: int, rows: int, storey: int, levels: int, columns: str) -> tuple[tuple, tuple]:
    cells = [(c, r) for r in range(rows) for c in range(cols)]
    rooms = tuple(room(f"{key}-{c}{r}", x0 + 16 * c, 16 * r, x0 + 16 * c + 16, 16 * r + 16, storey=storey, hall=key,
                       levels=levels, columns=columns) for c, r in cells)
    shared = tuple(Shared(f"{key}-{a}{b}", f"{key}-{c}{d}", "open", source=f"one hall {key}")
                   for a, b in cells for c, d in cells if (c, d) in ((a + 1, b), (a, b + 1)))
    return rooms, shared


def _keep() -> plan.Fixture:
    hall, hall_ways = _cells("keep", 16, 3, 2, 0, 2, "round")
    under, under_ways = _cells("under", 16, 3, 2, -1, 1, "square")
    towers = (room("keep-tw", 0, 0, 16, 16, levels=3), room("keep-te", 64, 16, 80, 32, levels=3))
    shared = hall_ways + under_ways + (
        Shared("keep-tw", "keep-00", "door", P.q(8), swing_into="keep-tw", source="way:hall-west tower"),
        Shared("keep-te", "keep-21", "door", P.q(24), swing_into="keep-te", source="way:hall-east tower"))
    openings = (_w("keep-11", "south", 40, "door", span="4.4", source="way:the keep's gate"),
                _w("keep-tw", "north", 8), _w("keep-tw", "west", 8), _w("keep-te", "east", 24), _w("keep-te", "south", 72),
                _w("keep-00", "north", 24), _w("keep-10", "north", 40), _w("keep-20", "north", 56))
    return _fixture("keep", "a castle keep: a great hall two storeys high on round columns over a vaulted undercroft, two "
                    "square towers three storeys high, battlements on every top edge, a gate arch, a round corner tower and "
                    "tower caps as models", hall + under + towers, shared, openings, (80, 32), roof=plan.BATTLEMENTS,
                    family="castle", towers=("keep-tw", "keep-te"), round_towers=((P.q(64), P.q(0)),),
                    climbs=(Climb("turning", "under-00", "keep-00", (P.q(18), P.q("1.3")), 90),))


def _curtain() -> plan.Fixture:
    rooms = (room("curtain-tw", 0, 0, 16, 16, levels=3), room("curtain-wall", 16, 4, 48, 12, levels=2),
             room("curtain-te", 48, 0, 64, 16, levels=3))
    shared = (Shared("curtain-wall", "curtain-tw", "door", P.q(8), swing_into="curtain-wall", source="way:west tower-wall passage"),
              Shared("curtain-wall", "curtain-te", "door", P.q(8), swing_into="curtain-wall", source="way:wall passage-east tower"))
    openings = (_w("curtain-tw", "west", 8, "door", source="way:the west tower's door"),
                _w("curtain-wall", "north", 24), _w("curtain-wall", "north", 40), _w("curtain-wall", "south", 32),
                _w("curtain-tw", "north", 8), _w("curtain-te", "east", 8), _w("curtain-te", "south", 56))
    return _fixture("curtain", "a curtain wall two storeys high between two square towers three storeys high, a passage in "
                    "the wall, battlements along both, caps on the towers as models", rooms, shared, openings, (64, 16),
                    roof=plan.BATTLEMENTS, family="castle", towers=("curtain-tw", "curtain-te"))


def _row_house(key: str, about: str, width: int, storeys: int, door: str, **extra) -> plan.Fixture:
    depth = 16
    rooms = (room(key, 0, 0, width, depth),) + tuple(room(f"{key}-up{i}", 0, 0, width, depth, i, decorative=True)
                                                     for i in range(1, storeys))
    openings = (_w(key, door, width / 2, "door", source="way:narrow"),) + tuple(
        _w(f"{key}-up{i}", door, width / 2, source=f"window:upper{i}") for i in range(1, storeys))
    return _fixture(key, about, rooms, (), openings, (width, depth), **extra)


def _fornost() -> plan.Fixture:
    return _row_house("fornost", "Fornost: high but very narrow stone house of three storeys, flat roof behind a parapet",
                      8, 3, "south", roof_form="flat", look=plan.Look(covering="slab"))


def _harry() -> plan.Fixture:
    return _row_house("harry", "Harry's Manor: the roof slopes only northwards, a tall front to the road", 16, 2, "south",
                      roof_form="mono", roof_high="south", ridge="along")


def _tharbad() -> plan.Fixture:
    return _row_house("tharbad", "Tharbad: dark stone house under a low slate roof a thief can walk", 16, 2, "south",
                      roof_form="low", look=plan.Look(covering="slate"))


def _mages() -> plan.Fixture:
    return _row_house("mages", "Bree: a foundation of solid stone five feet high, a timber frame and thatch above", 16, 2,
                      "north", look=plan.Look(covering="thatch"))


def _cottage() -> plan.Fixture:
    return _row_house("thatched", "Bree: a thatched cottage on a plinth", 16, 1, "north", look=plan.Look(covering="thatch"))


def _pony() -> plan.Fixture:
    return replace(plan.fixtures()["pony"], key="pony-town", tags=("town",))


def _entrance_design() -> plan.Fixture:
    return replace(_design("h11", "full"), key="h11", about="instance entrance: the guild design, offset door and a second entrance",
                   openings=_design("h11", "full").openings + (_w("front", "west", 40, "door", source="way:second entrance"),))


STONE_BASES = {"none": P.q(0), "plinth": P.PLINTH, "third": P.LEVEL / 3, "half": P.LEVEL / 2, "storey": P.LEVEL,
               "all": None}


def stone_height(base: str, fixture: plan.Fixture) -> Fraction:
    height = STONE_BASES[base]
    if height is not None:
        return height
    return max((r.storey + r.levels) * P.LEVEL for r in fixture.rooms)


IRREGULAR = 0.5


def _house(key, fixture, street, role, base, size_class, at=(0, 0), **extra) -> House:
    footprint = (fixture.size[0], fixture.size[1]) if fixture else (P.q(16), P.q(48))
    variation = extra.pop("variation", Variation(amount=IRREGULAR))
    plain = replace(fixture, stone_to=stone_height(base, fixture)) if fixture is not None else None
    fixture = vary(plain, variation) if plain is not None else None
    return House(variation=variation, plain=plain, key=key, about=fixture.about if fixture else extra.pop("about", key), street=street,
                 at=(P.q(at[0]), P.q(at[1])), role=role, base=base, size_class=size_class, fixture=fixture,
                 footprint=footprint, **extra)


def _lay(key: str, members: list[House | Gap], street: Street, start, face: str = "north") -> tuple[list[House], Frontage]:
    out, x = [], P.q(start)
    for m in members:
        if isinstance(m, Gap):
            x += m.width
            continue
        z = street.z0 - m.footprint[1] if face == "north" else street.z1
        out.append(replace(m, at=(x, z)))
        x += m.footprint[0]
    return out, Frontage(key, street.key, tuple(m if isinstance(m, Gap) else m.key for m in members))


PLOT_STOREYS = (1, 2, 3)
FRONT_OPENINGS = (1, 3)
COLUMN_STOREYS = 2
PLOT_COUNT = (2, 3)


def front_share(width: Fraction, stone: Fraction, windows: tuple[str, ...], door: bool,
                family: str) -> tuple[Fraction, Fraction] | None:
    trim, height = P.MEASURES[family].trim, P.STOREY - stone
    if trim is None or height <= 0:
        return None
    door_part = P.PARTS[P.KITS[family].apertures["door"][0]]
    frame = 2 * trim * height + (width - 2 * trim - (door_part.length if door else 0)) * trim
    clear = P.q(0)
    for key in windows:
        part = P.PARTS[key]
        o = part.opening
        frame += (part.length - o.clear) * (o.head - o.sill + 2 * trim) + 2 * o.clear * trim
        clear += o.clear * (o.head - o.sill)
    if door:
        o = door_part.opening
        frame += (door_part.length - o.clear) * (o.head + trim - stone) + o.clear * trim
        clear += o.clear * (o.head - stone)
    return frame, width * height - frame - clear


def frame_fits(width: Fraction, stone: Fraction, windows: tuple[str, ...], door: bool, family: str) -> bool:
    share = front_share(width, stone, windows, door, family)
    return share is None or share[0] <= P.MEASURES[family].frame_share * share[1]


def plot_bases(width: Fraction, real: bool, family: str) -> tuple[str, ...]:
    trim = P.MEASURES[family].trim or P.q(0)
    under = min(P.PARTS[k].opening.sill for k in P.KITS[family].apertures["window"]) - trim
    back = (P.KITS[family].apertures["window"][0],)
    return tuple(b for b, h in STONE_BASES.items() if h is not None and (h + trim <= under or h >= P.LEVEL)
                 and (not real or frame_fits(width, h, back, False, family)) and front_layouts(width, b, real, family))


def least_width(kind: str, family: str) -> Fraction:
    least = max(P.MEASURES[family].plot[0], P.least_plot(family))
    return max(least, plan.furnished_width(family)) if kind == "real" else least


def plot_range(kind: str, family: str) -> tuple[int, int]:
    return math.ceil(least_width(kind, family) / STEP), math.floor(P.MEASURES[family].plot[1] / STEP)


def _fills(kinds: tuple[str, ...], span: Fraction, family: str):
    ranges = [plot_range(k, family) for k in kinds]

    @functools.cache
    def fits(i: int, left: int, prior: int) -> bool:
        if i == len(kinds):
            return left == 0
        return any(fits(i + 1, left - w, w) for w in range(ranges[i][0], ranges[i][1] + 1) if w != prior and w <= left)

    units = span / STEP
    return ranges, fits if units.denominator == 1 else (lambda *_: False), int(units)


def _fillable(kinds: tuple[str, ...], span: Fraction, family: str) -> bool:
    _, fits, left = _fills(kinds, span, family)
    return fits(0, left, -1)


def _layouts(count: int) -> list[tuple[str, ...]]:
    return [tuple("real" if i == r else "fake" for i in range(count)) for r in range(count)]


def plot_layouts(span, family: str) -> list[tuple[str, ...]]:
    span = P.q(span)
    return [k for count in range(PLOT_COUNT[0], PLOT_COUNT[1] + 1) for k in _layouts(count) if _fillable(k, span, family)]


def plot_widths(key: str, span, kinds: tuple[str, ...], family: str, seed: int = 0) -> tuple[Fraction, ...]:
    span = P.q(span)
    kinds = tuple(kinds)
    ranges, fits, left = _fills(kinds, span, family)
    if not fits(0, left, -1):
        raise ValueError(f"{key}: plots {' '.join(kinds)} within the {family} plot range cannot fill {float(span):g} "
                         "with no two equal neighbours")
    rng = random.Random(f"{key}:plots:{seed}")
    out, prior = [], -1
    for i in range(len(kinds)):
        w = rng.choice([w for w in range(ranges[i][0], ranges[i][1] + 1)
                        if w != prior and w <= left and fits(i + 1, left - w, w)])
        out.append(w * STEP)
        left, prior = left - w, w
    return tuple(out)


@dataclass(frozen=True)
class WindowSet:
    columns: tuple[tuple[Fraction, str], ...]
    door: int | None
    storeys: tuple[tuple[int, ...], ...]


def _front_fits(width: Fraction, columns, door: int | None, family: str) -> bool:
    door_part = P.PARTS[P.KITS[family].apertures["door"][0]]
    found = [aperture("door" if i == door else "window", at, door_part.length if i == door else P.PARTS[part].length,
                      f"column{i}") for i, (at, part) in enumerate(columns)]
    return fit_run("front", width, found, family=family).ok


@functools.cache
def column_sets(width: Fraction, family: str) -> tuple[tuple[tuple[Fraction, str], ...], ...]:
    corner, gap = P.MEASURES[family].corner, P.MEASURES[family].surround_gap
    parts = P.KITS[family].apertures["window"]
    out = []

    def grow(columns, low):
        if columns:
            out.append(tuple(columns))
        if len(columns) == FRONT_OPENINGS[1]:
            return
        for part in parts:
            half = P.PARTS[part].length / 2
            at = math.ceil((low + half) / STEP) * STEP
            while at + half <= width - corner:
                grow(columns + [(at, part)], at + half + gap)
                at += STEP

    grow([], corner)
    return tuple(c for c in out if _front_fits(width, c, None, family)
                 and frame_fits(width, P.q(0), tuple(p for _, p in c), False, family))


@functools.cache
def front_layouts(width: Fraction, base: str, real: bool, family: str) -> tuple[tuple[tuple, int | None], ...]:
    extras, stone = P.KITS[family].extras, STONE_BASES[base]
    return tuple((c, d) for c in column_sets(width, family) for d in (range(len(c)) if real else (None,))
                 if (d is None or _front_fits(width, c, d, family)) and any(p not in extras for _, p in c)
                 and frame_fits(width, stone, tuple(p for i, (_, p) in enumerate(c) if i != d), d is not None, family))


def _opens_on(columns, door: int | None, storeys: int, extras: tuple[str, ...], i: int) -> list[int]:
    ground_reads = any(p not in extras for j, (_, p) in enumerate(columns) if j != door)
    return [n for n in range(storeys) if n > 0 or (i != door and (ground_reads or columns[i][1] not in extras))]


@functools.cache
def storey_layouts(width: Fraction, base: str, storeys: int, real: bool, family: str) -> tuple[tuple[tuple, int | None], ...]:
    extras, least = P.KITS[family].extras, min(COLUMN_STOREYS, storeys)
    return tuple((c, d) for c, d in front_layouts(width, base, real, family)
                 if all(len(_opens_on(c, d, storeys, extras, i)) >= least - (i == d) for i in range(len(c))))


def window_sets(width: Fraction, base: str, storeys: int, real: bool, family: str, rng: random.Random):
    extras, least = P.KITS[family].extras, min(COLUMN_STOREYS, storeys)
    layouts = storey_layouts(width, base, storeys, real, family)
    counts = sorted({len(c) for c, _ in layouts})
    while True:
        count = rng.choice(counts)
        columns, door = rng.choice([x for x in layouts if len(x[0]) == count])
        pools = [_opens_on(columns, door, storeys, extras, i) for i in range(len(columns))]
        used = [set(rng.sample(pool, rng.randint(least - (i == door), len(pool)))) | ({0} if i == door else set())
                for i, pool in enumerate(pools)]
        rows = []
        for n in range(storeys):
            row = [i for i in range(len(columns)) if n in used[i]]
            if not row:
                row = [rng.choice([i for i, pool in enumerate(pools) if n in pool])]
            if not _rooms_read(columns, door, n, row, extras):
                row.append(rng.choice([i for i, pool in enumerate(pools)
                                       if n in pool and i not in row and columns[i][1] not in extras]))
            for i in row:
                used[i].add(n)
            rows.append(tuple(sorted(row)))
        if not all(_rooms_read(columns, door, n, row, extras) for n, row in enumerate(rows)):
            raise AssertionError(f"window set on {float(width):g} shows a storey of extras only: {columns} {rows}")
        yield WindowSet(columns, door, tuple(rows))


def _rooms_read(columns, door: int | None, storey: int, row: tuple[int, ...], extras: tuple[str, ...]) -> bool:
    windows = [columns[i][1] for i in row if not (storey == 0 and i == door)]
    return not windows or any(p not in extras for p in windows)


def front_face(fixture: plan.Fixture, exit: str) -> tuple:
    rows = tuple(tuple((o.kind, o.span) for o in sorted(front_openings(fixture, exit, r), key=lambda o: o.at))
                 for r in sorted(fixture.rooms, key=lambda r: r.storey))
    return len(fixture.rooms), fixture.roof_form, fixture.look.covering, rows


def front_openings(fixture: plan.Fixture, exit: str, r) -> list[Opening]:
    return [o for o in fixture.openings if o.room == r.key and o.side == exit and on_side(fixture, o)]


def _plot(key: str, width: Fraction, storeys: int, real: bool, exit: str, look: tuple[str, str], family: str,
          windows: WindowSet) -> plan.Fixture:
    depth = P.CELL
    rooms = tuple(room(key if i == 0 else f"{key}-up{i}", 0, 0, width, depth, i, decorative=not (real and i == 0))
                  for i in range(storeys))
    window = P.PARTS[P.KITS[family].apertures["window"][0]].length
    door = P.PARTS[P.KITS[family].apertures["door"][0]].length
    openings = []
    for r, row in zip(rooms, windows.storeys):
        for i in row:
            at, part = windows.columns[i]
            if real and r.storey == 0 and i == windows.door:
                openings.append(_w(key, exit, at, "door", span=door, source=f"way:{exit}"))
            else:
                openings.append(_w(r.key, exit, at, source=f"window:{r.key}-{i}", span=P.PARTS[part].length))
    if real:
        openings.append(_w(key, OPPOSITE[exit], width / 2, span=window, source=f"window:{key}-back"))
    form, covering = look
    about = (f"narrow house on a {float(width):g} plot, the room's own, its door to the {exit}" if real else
             f"narrow decorative house on a {float(width):g} plot, sealed, never entered")
    return _fixture(key, about, rooms, (), tuple(openings), (width, depth), roof="z", roof_form=form,
                    look=plan.Look(covering=covering), family=family)


def split_frontage(key: str, street: Street, exit: str, span=P.CELL, family: str = P.NARROW_FAMILY,
                   seed: int = 0) -> tuple[list[House], Split]:
    layouts = plot_layouts(span, family)
    if not layouts:
        raise ValueError(f"{key}: no plot within the {family} plot range fills {float(span):g}")
    kinds = random.Random(f"{key}:layout:{seed}").choice(layouts)
    widths = plot_widths(key, span, kinds, family, seed)
    rng = random.Random(f"{key}:looks:{seed}")
    houses, prior, faces = [], None, set()
    for i, (kind, width) in enumerate(zip(kinds, widths)):
        plot, real = f"{key}-{i}", kind == "real"
        choices = [(n, look, base) for n in PLOT_STOREYS for look in P.roof_covers(family) for base in plot_bases(width, real, family)
                   if storey_layouts(width, base, n, real, family) and (n, look) not in faces and (prior is None or (n != prior[0] and look != prior[1] and base != prior[2]))]
        if not choices:
            raise ValueError(f"{key}: plot {plot} finds no storeys, look and base its row does not already show")
        storeys, look, base = rng.choice(choices)
        fixture = _plot(plot, width, storeys, real, exit, look, family, next(window_sets(width, base, storeys, real, family, rng)))
        house = _house(plot, fixture, street.key, "playable", base, "small", variation=Variation(seed, IRREGULAR))
        faults = checks.front_faults(built(house), P.MEASURES[family])
        if faults:
            raise AssertionError(f"{key}: plot {plot} was built from parts whose frame fits, yet {faults[0]}")
        prior = (storeys, look, base)
        faces.add((storeys, look))
        houses.append(house)
    real = houses[kinds.index("real")].key
    return houses, Split(key, exit, family, P.q(span), tuple(h.key for h in houses), real)


def touching(a: House, b: House) -> list[str]:
    ax0, az0, ax1, az1 = a.extent()
    bx0, bz0, bx1, bz1 = b.extent()
    along_z = min(az1, bz1) - max(az0, bz0)
    along_x = min(ax1, bx1) - max(ax0, bx0)
    sides = []
    if along_z > 1e-6 and ax1 == bx0:
        sides.append("east")
    if along_z > 1e-6 and ax0 == bx1:
        sides.append("west")
    if along_x > 1e-6 and az1 == bz0:
        sides.append("south")
    if along_x > 1e-6 and az0 == bz1:
        sides.append("north")
    return sides


def on_side(fixture: plan.Fixture, opening: Opening) -> bool:
    r = next(r for r in fixture.rooms if r.key == opening.room)
    w, d = fixture.size
    return {"east": r.x1 == w, "west": r.x0 == 0, "north": r.z0 == 0, "south": r.z1 == d}[opening.side]


def stretches(house: House, houses) -> list[tuple[str, float, float]]:
    x0, z0, x1, z1 = house.extent()
    out = []
    for o in houses:
        if o is house:
            continue
        ox0, oz0, ox1, oz1 = o.extent()
        for side in touching(house, o):
            lo, hi = (max(z0, oz0), min(z1, oz1)) if side in ("east", "west") else (max(x0, ox0), min(x1, ox1))
            out.append((side, lo, hi))
    return out


def walled(house: House, fixture: plan.Fixture, opening: Opening, touched: list[tuple[str, float, float]]) -> bool:
    if not on_side(fixture, opening):
        return False
    base = float(house.at[1] if opening.side in ("east", "west") else house.at[0])
    lo, hi = base + float(opening.at - opening.span / 2), base + float(opening.at + opening.span / 2)
    return any(side == opening.side and min(hi, b) - max(lo, a) > TOUCH for side, a, b in touched)


OPPOSITE = {"east": "west", "west": "east", "north": "south", "south": "north"}
FRONTS = ("the opposite front", "the nearer side front", "the farther side front")


def _fronts(r, o: Opening) -> list[str]:
    across = ("north", "south") if o.side in ("east", "west") else ("west", "east")
    far = {"north": o.at - r.z0, "south": r.z1 - o.at, "west": o.at - r.x0, "east": r.x1 - o.at}
    return [OPPOSITE[o.side]] + sorted(across, key=lambda s: far[s])


def _line(r, side: str) -> Fraction:
    return {"south": r.z1, "north": r.z0, "east": r.x1, "west": r.x0}[side]


def _spots(fixture: plan.Fixture, r, o: Opening, side: str) -> list[Fraction]:
    lo, hi = (r.z0, r.z1) if side in ("east", "west") else (r.x0, r.x1)
    stacked = [p.at for p in fixture.openings
               if p.room != r.key and p.side == side and _line(next(x for x in fixture.rooms if x.key == p.room), side) == _line(r, side)]
    kept = [o.at] if side == OPPOSITE[o.side] else []
    out = []
    for at in sorted(stacked) + kept + [lo + (hi - lo) * k / 4 for k in (2, 1, 3)]:
        if at not in out and lo <= at - o.span / 2 and at + o.span / 2 <= hi:
            out.append(at)
    return out


def _move(house: House, fixture: plan.Fixture, o: Opening, touched) -> tuple[plan.Fixture, tuple[str, str, str, str, str]]:
    r = next(r for r in fixture.rooms if r.key == o.room)
    start = f"{o.side} {o.at}"
    rest = tuple(p for p in fixture.openings if p is not o)
    refused: set[str] = set()
    for side, front in zip(_fronts(r, o), FRONTS):
        for at in _spots(fixture, r, o, side):
            moved = replace(o, side=side, at=at)
            if not on_side(fixture, moved) or walled(house, fixture, moved, touched):
                continue
            trial = replace(fixture, openings=rest + (moved,))
            wrong = plan.build(trial, 0)["diagnostics"]
            if not wrong:
                return trial, (o.source, o.room, start, f"{side} {at}", f"off a touching stretch to {front} of the room")
            refused |= {d["code"] for d in wrong}
    why = f"every free spot is refused by {', '.join(sorted(refused))}" if refused else "the room has no free front"
    return replace(fixture, openings=rest), (o.source, o.room, start, "", f"off a touching stretch; {why}")


def lost_shifts(variation: Variation, fixture: plan.Fixture) -> list[str]:
    there = {o.source for o in fixture.openings}
    return sorted({name for name, _ in variation.shifts if name not in there and any(m[0] == name for m in fixture.moved)})


def _gap(extent, side: str, other) -> float | None:
    x0, z0, x1, z1 = extent
    ox0, oz0, ox1, oz1 = other
    if side in ("north", "south"):
        if min(x1, ox1) - max(x0, ox0) <= TOUCH:
            return None
        return z0 - oz1 if side == "north" and oz1 <= z0 + TOUCH else oz0 - z1 if side == "south" and oz0 >= z1 - TOUCH else None
    if min(z1, oz1) - max(z0, oz0) <= TOUCH:
        return None
    return x0 - ox1 if side == "west" and ox1 <= x0 + TOUCH else ox0 - x1 if side == "east" and ox0 >= x1 - TOUCH else None


def street_side(h: House, street: Street) -> str | None:
    return next((s for s in plan.SIDES if _gap(h.extent(), s, street.rect()) is not None
                 and abs(_gap(h.extent(), s, street.rect())) <= TOUCH), None)


def street_width(street: Street) -> Fraction:
    return min(street.x1 - street.x0, street.z1 - street.z0)


def allowance(h: House, street: Street) -> Fraction:
    half = street_width(street) / 2 // REACH_STEP * REACH_STEP
    return half if h.allow is None else min(h.allow, half)


def street_front(h: House, streets: dict[str, Street], abut: tuple[str, ...]) -> str:
    front = street_side(h, streets[h.street]) if h.street in streets else None
    return "" if front is None or front in abut else front


def reach(h: House, streets: dict[str, Street], abut: tuple[str, ...]) -> tuple[tuple[str, Fraction], ...]:
    out: dict[str, Fraction] = {}
    for s in streets.values():
        side = street_side(h, s)
        if side is not None and side not in abut:
            out[side] = min(out.get(side, allowance(h, s)), allowance(h, s))
    return tuple(sorted((side, allow) for side, allow in out.items() if allow > 0))


def touch(house: House, houses) -> tuple[tuple[str, Fraction, Fraction], ...]:
    (x, z), (w, d) = house.at, house.footprint
    out = set()
    for o in houses:
        if o is house:
            continue
        (ox, oz), (ow, od) = o.at, o.footprint
        for side in touching(house, o):
            lo, hi = (max(z, oz) - z, min(z + d, oz + od) - z) if side in ("east", "west") else (max(x, ox) - x, min(x + w, ox + ow) - x)
            out.add((side, lo, hi))
    return tuple(sorted(out))


@functools.cache
def _corners(fixture: plan.Fixture) -> tuple[tuple[int, Fraction, Fraction], ...]:
    return tuple(sorted((v.storey, v.at[0], v.at[1]) for v in plan.lone_or_rooms(fixture)[2].values()
                        if "" in v.rooms and v.part is not None and v.box is not None))


def shown(house: House, houses) -> tuple[tuple[int, Fraction, Fraction], ...]:
    (x, z), (w, d) = house.at, house.footprint
    lift = plan.lift(house.plain)
    out = set()
    for o in houses:
        if o is house or o.fixture is None:
            continue
        sides = {s for s in touching(house, o) if s in ("west", "north")}
        if not sides or plan.lift(o.plain) != lift:
            continue
        for n, vx, vz in _corners(o.fixture):
            px, pz = o.at[0] + vx - x, o.at[1] + vz - z
            if ("west" in sides and px == 0 and 0 <= pz <= d) or ("north" in sides and pz == 0 and 0 <= px <= w):
                out.add((n, px, pz))
    return tuple(sorted(out))


def _abut(houses: list[House], streets: tuple[Street, ...]) -> list[House]:
    by_key = {s.key: s for s in streets}
    settled: dict[int, House] = {}

    def settle(i: int) -> None:
        if i in settled:
            return
        h = houses[i]
        for j, o in enumerate(houses):
            if j != i and any(s in ("west", "north") for s in touching(h, o)):
                settle(j)
        settled[i] = _abut_one(h, [settled.get(j, o) for j, o in enumerate(houses)], by_key)

    for i in range(len(houses)):
        settle(i)
    return [settled[i] for i in range(len(houses))]


def _abut_one(h: House, houses: list[House], by_key: dict[str, Street]) -> House:
    if h.plain is None:
        return h
    touched_local = touch(h, houses)
    sides = tuple(sorted({side for side, _, _ in touched_local}))
    posts = shown(h, houses)
    reaches = reach(h, by_key, sides)
    front = street_front(h, by_key, sides)
    if (touched_local, posts, reaches, front) == (h.plain.touch, h.plain.shown, h.plain.reach, h.plain.street):
        return h
    touched = stretches(h, houses)
    plain = replace(h.plain, touch=touched_local, shown=posts, reach=reaches, street=front)
    moves = []
    for o in h.plain.openings:
        if o.kind == "window" and walled(h, plain, o, touched):
            plain, move = _move(h, plain, o, touched)
            moves.append(move)
    plain = replace(plain, moved=tuple(moves))
    kept = plan.stranded_wrong(plain) or lost_shifts(h.variation, plain)
    fixture = None if h.fixture is None else plain if kept else vary(plain, h.variation)
    return replace(h, plain=plain, fixture=fixture)


def build_town() -> Town:
    q = P.q
    lane = Street("lane", "lane", q(0), q(0), q(150), q(0) + LANE_WIDTH)
    cross = Street("cross", "cross", q(150), q(-80), q(150) + CROSS_WIDTH, q(8))
    wide = Street("wide", "wide", q(0), q(-80), q(150), q(-80) + WIDE_WIDTH)
    square = Street("square", "square", q(158), q(-96), q(158) + SQUARE_SIDE, q(-96) + SQUARE_SIDE)
    slope = Street("slope", "slope", q(214), q(-96), q(340), q(-96) + LANE_WIDTH, slope=q("0.12"))
    narrow = Street("narrow", "narrow", q(214), q(-20), q(340), q(-20) + NARROW_WIDTH)
    alley_at = q(2) + 16 + 16 + 8 + 8
    alley = Street("alley", "alley", alley_at, q(-32), alley_at + ALLEY_WIDTH, q(0))
    streets = (lane, alley, cross, wide, square, slope, narrow)
    lane_row, lane_front = _lay("lane", [
        _house("h1", _h1(), "lane", "playable", "storey", "small", rows=("A4", "D3", "E5", "F1", "D1")),
        _house("h2", _h2(), "lane", "playable", "storey", "tall",
               rows=("C4", "D1", "D2", "F5", "Q2", "G6")),
        _house("h3", _h3(), "lane", "miniature", "plinth", "small", scale=q("0.5"), rows=("A2", "C3", "Q1", "Q5", "Q6", "Q7", "S3")),
        _house("h4", _h4(), "lane", "playable", "none", "small", hidden=("way:alley (secret)",), scale=q("0.5"), thin=(("h4-closet", q("0.19")),),
               rows=("Q1", "Q4", "Q10", "D2", "E3")),
        Gap("alley", ALLEY_WIDTH, "alley"),
        _house("h5", _h5(), "lane", "playable", "plinth", "small", rows=("B4", "C2", "E3")),
        _house("h15", _h15(), "lane", "playable", "plinth", "big", rows=("D1", "D2", "F5")),
        _house("h16", _h16(), "lane", "playable", "plinth", "small", rows=("D2", "E5")),
        _house("h9", _h9(), "lane", "playable", "third", "small", rows=("E2", "F2")),
    ], lane, 2)

    wide_row, wide_front = _lay("wide", [
        _house("h8", _h8(), "wide", "playable", "plinth", "big", rows=("C4", "E1")),
        _house("short", _short(), "wide", "playable", "none", "small", rows=("E1",)),
        _house("h6", _h6(), "wide", "playable", "third", "big",
               rows=("D1", "D2", "Q2", "FIX.1192", "E4", "F4")),
        Gap("ruin", q(6)),
        _house("h7", _pony(), "wide", "playable", "none", "big", rows=("C5", "F2", "F3", "A4")),
    ], wide, 4)

    square_row, square_front = _lay("square", [
        _house("h10", _design("h10", "full"), "square", "placeholder", "third", "small", design="guild", rows=("A3", "A5")),
        _house("h12", _design("h12", "half"), "square", "miniature", "none", "small", design="guild", scale=q("0.5"),
               rows=("A2", "A5")),
        Gap("ruin", q(4)),
        _house("h11", _entrance_design(), "square", "instance_entrance", "third", "small", design="guild", rows=("A1", "A5", "C5")),
    ], square, 162)

    slope_row, slope_front = _lay("slope", [
        _house("h13", _h13(), "slope", "playable", "storey", "small", rows=("E5", "Q6")),
        _house("h14", _h14(), "slope", "playable", "storey", "big", rows=("E5", "D2")),
    ], slope, 220)

    narrow_north, north_front = _lay("narrow-north", [
        _house("fornost", _fornost(), "narrow", "playable", "all", "small"),
        _house("harry", _harry(), "narrow", "playable", "half", "small"),
        _house("tharbad", _tharbad(), "narrow", "playable", "all", "small"),
    ], narrow, 220)
    plots, cell = split_frontage("cell", narrow, exit="north")
    narrow_south, south_front = _lay("narrow-south", [
        _house("mages", _mages(), "narrow", "playable", "half", "small"),
        _house("thatched", _cottage(), "narrow", "playable", "plinth", "small"),
    ] + plots, narrow, 220, face="south")
    frontages = (lane_front, wide_front, square_front, slope_front, north_front, south_front)
    town_rows = _abut([replace(h, fixture=None) if h.role == "placeholder" else h
                       for h in lane_row + wide_row + square_row + slope_row + narrow_north + narrow_south], streets)

    outer = [
        replace(_house("khuzur", _khuzur(), "camp", "walkable_outer_house", "none", "big", rows=("C1", "B1", "B2", "B3"),
                       hidden=("way:camp (hidden door north)",)), at=(q(-200), q(-60))),
        replace(_house("far-entrance", replace(_design("far-entrance", "full"), key="far-entrance"), "road", "instance_entrance",
                       "plinth", "small", design="guild", rows=("B1", "B2", "B3", "B4", "B5", "S1", "S6")), at=(q(-250), q(-110))),
        replace(_house("far-lot", None, "road", "placeholder", "none", "small", design="guild", rows=("B1", "A3"),
                       about="placeholder lot on open land"), at=(q(-290), q(-110))),
        replace(_house("dwarf-hall", _dwarf_hall(), "rock", "underground_hall", "none", "big",
                       rows=("D1", "D2", "E1", "F5", "G1")), at=(q(-240), q(90))),
        replace(_house("dwarf-great", _dwarf_great(), "rock", "underground_hall", "none", "big", rows=("G1",)),
                at=(q(-240), q(140))),
        replace(_house("dwarf-high", _dwarf_high(), "rock", "underground_hall", "none", "big", rows=("G1",)),
                at=(q(-150), q(90))),
        replace(_house("dwarf-fluted", _dwarf_fluted(), "rock", "underground_hall", "none", "big", rows=("G1",)),
                at=(q(-150), q(140))),
        replace(_house("colonnade-hall", _colonnade_hall(), "rock", "underground_hall", "none", "big", rows=("G1", "G7")),
                at=(q(-60), q(140))),
        replace(_house("moria-nave", _moria_nave(), "rock", "underground_hall", "none", "big", rows=("G1",)),
                at=(q(-150), q(220))),
        replace(_house("hypostyle-hall", _hypostyle_hall(), "rock", "underground_hall", "none", "big", rows=("G1",)),
                at=(q(-240), q(220))),
        replace(_house("wall-stair-hall", _wall_stair_hall(), "rock", "underground_hall", "none", "big", rows=("G1",)),
                at=(q(-150), q(400))),
        replace(_house("mural-house", _mural_house(), "camp", "walkable_outer_house", "none", "big", rows=("G7",)),
                at=(q(-60), q(90))),
        replace(_house("mural-cave", _mural_cave(), "rock", "underground_hall", "none", "small", rows=("G7",)),
                at=(q(-60), q(220))),
        replace(_house("keep", _keep(), "castle", "walkable_outer_house", "none", "big", rows=("G1",)), at=(q(-240), q(320))),
        replace(_house("curtain", _curtain(), "castle", "walkable_outer_house", "none", "big", rows=("G1",)), at=(q(-120), q(320))),
    ]
    houses = tuple(town_rows + outer)

    town_rect = (q(-8), q(-160), q(344), q(24))
    rings = (
        Ring("town-ring", "town_wall", town_rect, ((q(-8), q(12)),), q(2), rows=("C7", "P6", "P4")),
        Ring("village", "palisade", (q(-320), q(20), q(-260), q(80)), ((q(-290), q(20)), (q(-260), q(50))), q("0.6"),
             rows=("D5", "P1", "P2", "P3", "P4")),
        Ring("castle", "castle_wall", (q(-360), q(-60), q(-320), q(0)), ((q(-320), q(-30)),), q(4), rows=("I2", "I3", "D5")),
    )
    props = (Prop("lamp", "lamp", q(182), q(-72), q("0.5")), Prop("well", "well", q(196), q(-72), q(2)),
             Prop("sign", "sign", q(170), q(-72), q("0.5")))
    camp = (q(-210), q(-120), q(-160), q(-76))
    return Town(streets, houses, rings, props, camp, _checklist(houses, rings), frontages, (cell,))


EXTRA_ROWS = {
    "h1": ("F1", "E1", "G6"), "h2": ("G6", "F5"), "h4": ("F5",), "h5": ("C2", "F1", "B5", "B6", "B7", "E3"),
    "h6": ("C2", "F1", "G6"), "h7": ("C3", "C4", "B5", "B6", "B7", "E2", "F4"), "h8": ("C4",), "h14": ("G6",),
    "far-entrance": ("G1", "B5", "B6", "B7"), "khuzur": ("G1",), "h11": ("D8", "C5"), "h12": ("C3", "C6", "Q7", "P5"),
    "h13": ("D2",), "h3": ("D4",), "h9": ("D6",),
}
EXTRA_RING_ROWS = {"castle": ("I1",), "village": ("P5",)}


def _checklist(houses, rings) -> dict[str, tuple[str, ...]]:
    out: dict[str, list[str]] = {}
    for h in houses:
        for row in h.rows + EXTRA_ROWS.get(h.key, ()):
            out.setdefault(row, []).append(h.key)
    for r in rings:
        for row in r.rows + EXTRA_RING_ROWS.get(r.key, ()):
            out.setdefault(row, []).append(r.key)
    return {k: tuple(v) for k, v in sorted(out.items())}


def fixtures() -> dict[str, plan.Fixture]:
    return {h.fixture.key: h.fixture for h in build_town().houses if h.fixture is not None}


def plain(key: str) -> plan.Fixture:
    return {h.key: h.plain for h in build_town().houses if h.plain is not None}[key]


def built(house: House) -> dict | None:
    return plan.build(house.fixture, 0) if house.fixture is not None else None


def placed(house: House, doc: dict | None = None) -> list[dict]:
    if house.fixture is None:
        return []
    doc = doc or plan.build(house.fixture, 0)
    dx = float(house.at[0] + house.fixture.pivot[0])
    dz = float(house.at[1] + house.fixture.pivot[1])
    out = []
    for p in doc["placements"]:
        e = checks.extents(p)
        o = p["origin"]
        out.append({"key": p["key"], "role": p["role"], "part": p["part"], "shape": p["shape"], "size": p["size"],
                    "yaw": p["yaw"], "pitch": p["pitch"], "apex": p.get("apex", 0.5), "origin": (o[0] + dx, o[1], o[2] + dz),
                    "box": (e[0] + dx, e[1], e[2] + dz, e[3] + dx, e[4], e[5] + dz),
                    **({"points": p["points"], "faces": p["faces"]} if p["shape"] == "hull" else {})})
    return out


def section(p: dict, x: float, z: float) -> tuple[float, float] | None:
    ox, oy, oz = p["origin"]
    sx, sy, sz = p["size"]
    yaw, pitch = math.radians(p["yaw"]), math.radians(p["pitch"])
    cy, sn = math.cos(yaw), math.sin(yaw)
    if p["shape"] == "hull":
        cut = H.section(p["points"], p["faces"], (x - ox) * cy - (z - oz) * sn, (x - ox) * sn + (z - oz) * cy, TOUCH)
        return None if cut is None else (oy + cut[0], oy + cut[1])
    if p["shape"] == "prism" and abs(pitch) < 1e-9:
        s = (x - ox) * cy - (z - oz) * sn
        w = (x - ox) * sn + (z - oz) * cy
        if abs(s) > sx / 2 + TOUCH or abs(w) > sz / 2 + TOUCH:
            return None
        s = max(-sx / 2, min(sx / 2, s))
        peak = -sx / 2 + p["apex"] * sx
        run = peak + sx / 2 if s <= peak else sx / 2 - peak
        rise = 1.0 if run <= 1e-9 else (s + sx / 2 if s <= peak else sx / 2 - s) / run
        return oy - sy / 2, oy - sy / 2 + sy * rise
    cp, sp = math.cos(pitch), math.sin(pitch)
    axes = ((cy, 0.0, -sn), (sn * sp, cp, cy * sp), (sn * cp, -sp, cy * cp))
    lo, hi = -math.inf, math.inf
    for (ux, uy, uz), half in zip(axes, (sx / 2 + TOUCH, sy / 2 + TOUCH, sz / 2 + TOUCH)):
        base = (x - ox) * ux - oy * uy + (z - oz) * uz
        if abs(uy) < 1e-9:
            if abs(base) > half:
                return None
            continue
        a, c = (-half - base) / uy, (half - base) / uy
        lo, hi = max(lo, min(a, c)), min(hi, max(a, c))
    return (lo, hi) if lo <= hi else None


def _flat(box) -> tuple[float, float, float, float]:
    return box[0], box[2], box[3], box[5]


def _overlap_2d(a, b) -> tuple[float, float]:
    return min(a[2], b[2]) - max(a[0], b[0]), min(a[3], b[3]) - max(a[1], b[1])


def _overlap_3d(a, b) -> float:
    d = [min(a[i + 3], b[i + 3]) - max(a[i], b[i]) for i in range(3)]
    return 0.0 if min(d) <= TOUCH else d[0] * d[1] * d[2]


def is_roof(p: dict) -> bool:
    return p["part"] in ROOF_ROLES or p["role"] == "roof"


def house_faults(house: House) -> dict[str, list[str]]:
    return checks.run_all(house.fixture) if house.fixture else {}


def street_faults(town: Town, cache: dict[str, list[dict]]) -> list[str]:
    out = []
    for h in town.houses:
        for s in town.streets:
            if s.key != h.street:
                continue
            sx0, sz0, sx1, sz1 = s.rect()
            for p in cache[h.key]:
                if not checks.reaching(p["role"], p["box"][4]):
                    continue
                ox, oz = _overlap_2d(_flat(p["box"]), (sx0, sz0, sx1, sz1))
                if ox <= 1e-6 or oz <= 1e-6:
                    continue
                depth = min(ox, oz) if s.kind == "square" else (oz if sx1 - sx0 > sz1 - sz0 else ox)
                allow = float(allowance(h, s))
                if depth > allow + TOUCH:
                    out.append(f"{h.key} {p['key']} reaches {depth:.2f} into {s.key} (allowed {allow:g})")
        for prop in town.props:
            for p in cache[h.key]:
                bx = _flat(p["box"])
                r = float(prop.radius)
                if min(bx[2], float(prop.x) + r) - max(bx[0], float(prop.x) - r) > 1e-6 and \
                        min(bx[3], float(prop.z) + r) - max(bx[1], float(prop.z) - r) > 1e-6:
                    out.append(f"{h.key} {p['key']} stands on {prop.key}")
    return out


def _solid(p: dict) -> bool:
    return (p["role"] not in checks.OPEN_ROLES) and not (p["role"] == "detail" and p["size"][2] <= P.FACE_RELIEF)


def hull(house: House, pieces: list[dict]) -> tuple[float, float, float, float]:
    x0, z0, x1, z1 = house.extent()
    for p in pieces:
        b = _flat(p["box"])
        x0, z0, x1, z1 = min(x0, b[0]), min(z0, b[1]), max(x1, b[2]), max(z1, b[3])
    return x0, z0, x1, z1


def _near(a: tuple[float, float, float, float], b: tuple[float, float, float, float]) -> bool:
    return a[0] <= b[2] and b[0] <= a[2] and a[1] <= b[3] and b[1] <= a[3]


def _covered(spans: list[tuple[float, float]], lo: float, top: float) -> tuple[float, float] | None:
    reach = lo
    for a, b in sorted(spans):
        if reach >= top - FLUSH_SLACK:
            return None
        if a > reach + FLUSH_SLACK:
            return reach, min(a, top)
        reach = max(reach, b)
    return None if reach >= top - FLUSH_SLACK else (reach, top)


def flush_faults(house: House, doc: dict, pieces: list[dict], sides: list[tuple[str, float, float]]) -> list[str]:
    x0, z0, x1, z1 = house.extent()
    lift = float(doc["inputs"]["floor"])
    out = []
    for side, lo, hi in sides:
        line = {"east": x1, "west": x0, "north": z0, "south": z1}[side]
        inward = {"east": -TOUCH, "west": TOUCH, "north": TOUCH, "south": -TOUCH}[side]
        across, along = (0, 2) if side in ("east", "west") else (2, 0)
        on = [p for p in pieces if _solid(p) and p["box"][across] - TOUCH <= line + inward <= p["box"][across + 3] + TOUCH]
        cuts = sorted({lo, hi} | {c for p in on for c in (p["box"][along], p["box"][along + 3]) if lo < c < hi})
        for a, b in zip(cuts, cuts[1:]):
            fault = None
            for t in (0.25, 0.5, 0.75):
                u = a + (b - a) * t
                x, z = (line + inward, u) if along == 2 else (u, line + inward)
                spans = [(s, p) for p in on if (s := section(p, x, z)) is not None]
                if not spans:
                    fault = f"{house.key} {side}: no wall face on the plot line at {u:.2f}"
                    break
                lids = [s for s, p in spans if p["part"] == "roof_plane"]
                top = min(lids, key=lambda s: s[0])[1] if lids else max(s[1] for s, _ in spans)
                gap = _covered([s for s, _ in spans], lift, top)
                if gap is None:
                    continue
                if any(is_roof(p) and abs(s[0] - gap[1]) <= FLUSH_SLACK for s, p in spans):
                    fault = f"{house.key} {side}: the wall stops at {gap[0]:.2f} below the flush roof edge ({gap[1]:.2f}) at {u:.2f}"
                else:
                    fault = f"{house.key} {side}: the wall face on the plot line opens {gap[0]:.2f}..{gap[1]:.2f} at {u:.2f}"
                break
            if fault:
                out.append(fault)
                break
    return out


def opening_faults(town: Town) -> list[str]:
    out = []
    for h in town.houses:
        touched = stretches(h, town.houses)
        for f in (h.plain, h.fixture):
            if f is None:
                continue
            for o in f.openings:
                if walled(h, f, o, touched):
                    out.append(f"{h.key} {o.kind} in {o.room} opens on the {o.side} side where it stands wall to wall")
        if h.plain is not None:
            for name in lost_shifts(h.variation, h.plain):
                out.append(f"{h.key} variation shifts {name}, which left the house off a touching stretch")
    return out


def neighbour_faults(town: Town, cache: dict[str, list[dict]]) -> list[str]:
    out = frontage_faults(town)
    hulls = {h.key: hull(h, cache[h.key]) for h in town.houses}
    for i, a in enumerate(town.houses):
        for b in town.houses[i + 1:]:
            if not _near(hulls[a.key], hulls[b.key]):
                continue
            solid_b = [p for p in cache[b.key] if _solid(p)]
            for pa in (p for p in cache[a.key] if _solid(p)):
                hit = next((pb for pb in solid_b if _overlap_3d(pa["box"], pb["box"])), None)
                if hit:
                    out.append(f"{a.key} ({pa['key']}) and {b.key} ({hit['key']}) share volume")
                    break
            for own, other in ((a, b), (b, a)):
                plot = other.extent()
                for p in cache[own.key]:
                    ox, oz = _overlap_2d(_flat(p["box"]), plot)
                    if _solid(p) and ox > TOUCH and oz > TOUCH:
                        out.append(f"{own.key} {p['key']} reaches {min(ox, oz):.2f} over the plot of {other.key}")
                        break
    return out


def frontage_faults(town: Town) -> list[str]:
    out = []
    by_key = {h.key: h for h in town.houses}
    streets = {s.key: s for s in town.streets}
    for f in town.frontages:
        prev, gap = None, None
        for m in f.members:
            if isinstance(m, Gap):
                gap = m
                continue
            h = by_key[m]
            if prev is not None:
                space = float(h.at[0] - prev.at[0] - prev.footprint[0])
                if gap is None and not touching(prev, h):
                    out.append(f"{f.key}: {prev.key} and {h.key} stand {space:g} apart where the row has no gap")
                if gap is not None:
                    out.extend(f"{f.key}: {e}" for e in _gap_faults(gap, prev, h, space, streets))
            prev, gap = h, None
    return out


def _front_faults(s: Split, h: House) -> list[str]:
    rows = [(r, front_openings(h.fixture, s.exit, r)) for r in sorted(h.fixture.rooms, key=lambda r: r.storey)]
    low, high = FRONT_OPENINGS
    faults = [f"storey {r.storey} of {h.key} shows {len(row)} openings to the {s.exit}, a narrow front holds {low} to {high}"
              for r, row in rows if not low <= len(row) <= high]
    slits = {P.PARTS[p].length for p in P.KITS[h.fixture.family].extras}
    faults += [f"storey {r.storey} of {h.key} shows only slits to the {s.exit}, a storey needs a room window"
               for r, row in rows if (w := [o for o in row if o.kind == "window"]) and all(o.span in slits for o in w)]
    if len(rows) > 1:
        faults += [f"{o.source} of {h.key} stands in no column: no other storey opens at {float(o.at):g}"
                   for r, row in rows for o in row
                   if not any(p.at == o.at for q, other in rows if q is not r for p in other)]
    return [f"{s.key}: {f}" for f in faults]


def split_faults(town: Town, docs: dict[str, dict | None] | None = None) -> list[str]:
    out = []
    by_key = {h.key: h for h in town.houses}
    for s in town.splits:
        plots = sorted((by_key[k] for k in s.plots), key=lambda h: h.at[0])
        real = [h for h in plots if any(not r.decorative for r in h.fixture.rooms)]
        if [h.key for h in real] != [s.real]:
            out.append(f"{s.key}: holds {len(real)} real plots ({', '.join(h.key for h in real) or 'none'}), "
                       f"needs exactly {s.real}")
        exits = [o for h in real for o in h.fixture.openings
                 if o.kind == "door" and o.side == s.exit and on_side(h.fixture, o)
                 and not next(r for r in h.fixture.rooms if r.key == o.room).decorative]
        if not exits:
            out.append(f"{s.key}: the real plot holds no door to the {s.exit}, the room's exit")
        for h in real:
            doc = (docs or {}).get(h.key) or built(h)
            if not any(p["part"] == "furnishing" for p in doc["placements"]):
                out.append(f"{s.key}: the real plot {h.key} holds no table on free floor")
        for h in plots:
            if h.key == s.real:
                continue
            f = h.fixture
            if any(not r.decorative for r in f.rooms) or f.climbs or any(o.kind != "window" for o in f.openings):
                out.append(f"{s.key}: decorative plot {h.key} is not sealed: every room decorative, no door, no climb")
            doc = (docs or {}).get(h.key) or built(h)
            if any(p["part"] == "furnishing" for p in doc["placements"]):
                out.append(f"{s.key}: decorative plot {h.key} is furnished")
            touched = stretches(h, town.houses)
            out.extend(f"{s.key}: decorative plot {h.key} has {o.source} on a touching stretch"
                       for o in f.openings if walled(h, f, o, touched))
        for h in plots:
            least = least_width("real" if h.key == s.real else "fake", s.family)
            most = P.MEASURES[s.family].plot[1]
            if h.footprint[0] < least:
                out.append(f"{s.key}: plot {h.key} is {float(h.footprint[0]):g} wide, under the {s.family} least of {float(least):g}")
            if h.footprint[0] > most:
                out.append(f"{s.key}: plot {h.key} is {float(h.footprint[0]):g} wide, over the {s.family} most of {float(most):g}")
        out.extend(f"{s.key}: plot {h.key} wears a {h.fixture.roof_form} {h.fixture.look.covering} roof with {h.fixture.roof_ends} ends, "
                   f"not one of the {s.family} roofs" for h in plots
                   if not P.wears(s.family, h.fixture.roof_form, h.fixture.look.covering, h.fixture.roof_ends))
        if not PLOT_COUNT[0] <= len(plots) <= PLOT_COUNT[1]:
            out.append(f"{s.key}: holds {len(plots)} plots, a split holds {PLOT_COUNT[0]} to {PLOT_COUNT[1]}")
        out.extend(f"{s.key}: plots {a.key} and {b.key} are both {float(a.footprint[0]):g} wide"
                   for a, b in zip(plots, plots[1:]) if a.footprint[0] == b.footprint[0])
        out.extend(f for h in plots for f in _front_faults(s, h))
        seen: dict[tuple, str] = {}
        for h in plots:
            face = front_face(h.fixture, s.exit)
            if face in seen:
                out.append(f"{s.key}: plots {seen[face]} and {h.key} share a face: storeys, roof and front windows alike")
            seen.setdefault(face, h.key)
        for a, b in zip(plots, plots[1:]):
            if b.at[0] != a.at[0] + a.footprint[0] or b.at[1] != a.at[1]:
                out.append(f"{s.key}: plot {b.key} starts at {float(b.at[0]):g}, the frontage reaches {float(a.at[0] + a.footprint[0]):g}")
        if plots and plots[-1].at[0] + plots[-1].footprint[0] != plots[0].at[0] + s.span:
            out.append(f"{s.key}: the plots reach {float(plots[-1].at[0] + plots[-1].footprint[0]):g}, the frontage ends at "
                       f"{float(plots[0].at[0] + s.span):g}")
    return out


def _gap_faults(gap: Gap, a: House, b: House, space: float, streets: dict[str, Street]) -> list[str]:
    out = []
    if gap.width <= 0 or abs(space - float(gap.width)) > 1e-6:
        out.append(f"the {gap.kind} gap between {a.key} and {b.key} is {space:g}, laid as {float(gap.width):g}")
    if gap.kind == "alley":
        s = streets.get(gap.street)
        if s is None or float(s.x0) != a.extent()[2] or float(s.x1) != b.extent()[0]:
            out.append(f"the alley gap between {a.key} and {b.key} holds no street {gap.street or '(none)'} wall to wall")
    elif gap.kind != "ruin":
        out.append(f"the gap between {a.key} and {b.key} is a {gap.kind}: a row breaks only for an alley or a ruin")
    return out


def _corner_at(house: House, v: dict) -> tuple[float, float, float]:
    px, pz = house.fixture.pivot
    return (round(v["at"][0] + float(house.at[0] + px), plan.ROUND), round(v["at"][1], plan.ROUND),
            round(v["at"][2] + float(house.at[1] + pz), plan.ROUND))


def exposed_corner_faults(town: Town, docs: dict[str, dict | None]) -> list[str]:
    houses = [h for h in town.houses if docs.get(h.key) is not None]
    posts = {(_corner_at(h, v), h.key) for h in houses for v in docs[h.key]["vertices"]
             if v["outer"] and v["part"] is not None and v["face"] is not None}
    return [f"{h.key}: {v['key']} gives its post away, yet no neighbour shows a post at "
            f"{', '.join(f'{c:g}' for c in _corner_at(h, v))}"
            for h in houses for v in docs[h.key]["vertices"]
            if v["outer"] and v["part"] is not None and v["box"] is not None and v["face"] is None
            and not any((_corner_at(h, v), o.key) in posts for o in houses if o is not h)]


def town_faults(town: Town | None = None) -> dict[str, list[str]]:
    town = town or build_town()
    docs = {h.key: built(h) for h in town.houses}
    cache = {h.key: placed(h, docs[h.key]) for h in town.houses}
    flush = [f for h in town.houses if docs[h.key] is not None
             for f in flush_faults(h, docs[h.key], cache[h.key], stretches(h, town.houses))]
    found = {"streets": street_faults(town, cache), "neighbours": neighbour_faults(town, cache), "flush": flush,
             "openings": opening_faults(town), "splits": split_faults(town, docs),
             "corners": exposed_corner_faults(town, docs)}
    for h in town.houses:
        faults = house_faults(h)
        for name, rows in faults.items():
            found.setdefault(f"house {h.key}", []).extend(f"{name}: {r}" for r in rows)
    return {k: v for k, v in found.items() if v}

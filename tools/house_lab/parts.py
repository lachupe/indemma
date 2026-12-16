from __future__ import annotations

from dataclasses import dataclass, field
from fractions import Fraction

from bake.inputs import folk
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT


def q(value) -> Fraction:
    return Fraction(str(value))


CELL = q(CELL_UNITS)
LEVEL = q(LEVEL_HEIGHT)
FOLK = folk.size_of("mannish")
STOREY = q(FOLK["storey"])
RISE = q(FOLK["rise"])
WALL_DEPTH = q(1)
SKIN = q("0.3")
CORNER = q("1.3")
FLOOR_DEPTH = q("0.3")
JOIST_ZONE = LEVEL - STOREY
RIDGE_SIZE = q("0.5")
LEAF = q("0.1")
COURSE = q("0.5")
RISER = q("0.25")
TREAD = q("0.35")
PLINTH = q("0.3")
HEADER = q("0.4")
LEAN_MIN_PITCH = 10.0


@dataclass(frozen=True)
class RoofStandIn:
    eave: Fraction
    verge: Fraction
    thick: Fraction
    owner: str

    def row(self) -> dict:
        return {"owner": self.owner, "eave": float(self.eave), "verge": float(self.verge), "thick": float(self.thick)}


ROOF_STAND_IN = RoofStandIn(eave=q("0.8"), verge=q("0.5"), thick=q("0.3"), owner="roof.numbers")


@dataclass(frozen=True)
class Opening:
    clear: Fraction
    sill: Fraction
    head: Fraction


@dataclass(frozen=True)
class Part:
    key: str
    family: str
    length: Fraction | None
    least: Fraction = q(0)
    most: Fraction = q(0)
    opening: Opening | None = None
    projection: tuple[Fraction, Fraction] = (q(0), q(0))
    variants: tuple[str, ...] = field(default=("block",))

    def adjustable(self) -> bool:
        return self.length is None

    def fits(self, width: Fraction) -> bool:
        if self.length is not None:
            return self.length == width
        return self.least < width <= self.most


PARTS: dict[str, Part] = {p.key: p for p in (
    Part("wall", "bay", q(4), variants=("block", "beam")),
    Part("wall_half", "bay", q(2), variants=("block", "beam")),
    Part("plain_end", "infill", None, least=q(0), most=q(2)),
    Part("window", "aperture", q(4), opening=Opening(q("1.6"), q("1.2"), q("3.0")), projection=(q("0.2"), q(0)),
         variants=("block", "deep")),
    Part("door", "aperture", q(4), opening=Opening(q("2.0"), q(0), q("3.0")), projection=(q("0.2"), q(0))),
    Part("gate", "aperture", q("4.4"), opening=Opening(q("2.75"), q(0), q("3.4")), projection=(q("0.2"), q(0))),
    Part("secret_panel", "aperture", q(4), opening=Opening(q("2.0"), q(0), q("3.0"))),
    Part("open_passage", "passage", None, least=q(0), most=q(10000)),
    Part("corner_post", "frame", CORNER),
)}

FILL_BAYS = ("wall", "wall_half")
APERTURE_PARTS = {"window": ("window",), "door": ("door", "gate"), "secret": ("secret_panel",)}
HIDDEN_PARTS = ("secret_panel",)

MATERIALS: dict[str, str] = {
    "wall": "plaster", "wall_half": "plaster", "plain_end": "plaster", "secret_panel": "plaster", "secret_leaf": "plaster",
    "backing": "rubble", "window": "timber", "door": "timber", "gate": "timber", "corner_post": "timber",
    "open_passage": "timber", "door_leaf": "plank", "blind_glass": "glass", "floor": "boards", "ceiling": "boards",
    "footing": "stone", "step": "stone", "threshold": "stone", "roof_plane": "shingle", "gable": "plaster",
    "ridge": "ridge", "flashing": "lead", "chimney": "stone", "chimney_cap": "stone", "porch": "boards", "post": "timber",
    "lean_to": "shingle", "sign_board": "paint", "lamp": "iron", "furnishing": "oak", "ground": "earth",
}


def material(part: str) -> str:
    return MATERIALS.get(part, "plaster")


def surround_for(kind: str, span: Fraction) -> Part | None:
    for key in APERTURE_PARTS.get(kind, ()):
        if PARTS[key].fits(span):
            return PARTS[key]
    return None


def folk_door_fits(opening: Opening) -> bool:
    wide, tall = FOLK["door_wide"], FOLK["door_tall"]
    height = opening.head - opening.sill
    return q(wide[0]) <= opening.clear <= q(wide[1]) and q(tall[0]) <= height <= q(tall[1])

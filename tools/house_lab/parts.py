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
JOIST_ZONE = LEVEL - STOREY


@dataclass(frozen=True)
class RoofStandIn:
    eave: Fraction
    verge: Fraction
    thick: Fraction
    owner: str

    def row(self) -> dict:
        return {"owner": self.owner, "eave": float(self.eave), "verge": float(self.verge), "thick": float(self.thick)}


@dataclass(frozen=True)
class Measures:
    wall_depth: Fraction
    skin: Fraction
    corner: Fraction
    floor_depth: Fraction
    ridge: Fraction
    leaf: Fraction
    course: Fraction
    riser: Fraction
    tread: Fraction
    plinth: Fraction
    header: Fraction
    lean_min_pitch: float
    roof: RoofStandIn


TIMBER_HOUSE = Measures(wall_depth=q(1), skin=q("0.3"), corner=q("1.3"), floor_depth=q("0.3"), ridge=q("0.5"), leaf=q("0.1"),
                        course=q("0.5"), riser=q("0.25"), tread=q("0.35"), plinth=q("0.3"), header=q("0.4"),
                        lean_min_pitch=10.0, roof=RoofStandIn(eave=q("0.8"), verge=q("0.5"), thick=q("0.3"),
                                                              owner="roof.numbers"))
DEFAULT_FAMILY = "timber_house"
MEASURES: dict[str, Measures] = {DEFAULT_FAMILY: TIMBER_HOUSE}
M = MEASURES[DEFAULT_FAMILY]
WALL_DEPTH, SKIN, CORNER, FLOOR_DEPTH = M.wall_depth, M.skin, M.corner, M.floor_depth
RIDGE_SIZE, LEAF, COURSE, RISER, TREAD, PLINTH, HEADER = M.ridge, M.leaf, M.course, M.riser, M.tread, M.plinth, M.header
LEAN_MIN_PITCH = M.lean_min_pitch
ROOF_STAND_IN = M.roof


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


FAMILY_PARTS: dict[str, dict[str, Part]] = {DEFAULT_FAMILY: {p.key: p for p in (
    Part("wall", "bay", q(4), variants=("block", "beam")),
    Part("wall_half", "bay", q(2), variants=("block", "beam")),
    Part("plain_end", "infill", None, least=q(0), most=q(2)),
    Part("window", "aperture", q(4), opening=Opening(q("1.6"), q("1.2"), q("3.0")), projection=(q("0.2"), q(0)),
         variants=("block", "deep")),
    Part("door", "aperture", q(4), opening=Opening(q("2.0"), q(0), q("3.0")), projection=(q("0.2"), q(0))),
    Part("gate", "aperture", q("4.4"), opening=Opening(q("2.75"), q(0), q("3.4")), projection=(q("0.2"), q(0))),
    Part("secret_panel", "aperture", q(4), opening=Opening(q("2.0"), q(0), q("3.0"))),
    Part("open_passage", "passage", None, least=q(0), most=q(10000)),
    Part("post_outside", "frame", CORNER),
    Part("post_inside", "frame", CORNER),
    Part("post_tee", "frame", CORNER),
    Part("post_cross", "frame", CORNER),
    Part("post_free", "frame", CORNER),
    Part("post_along", "frame", CORNER),
)}}
PARTS = FAMILY_PARTS[DEFAULT_FAMILY]

VERTEX_KINDS = ("outside", "inside", "tee", "cross", "along", "free")
FAMILY_POSTS: dict[str, dict[str, str | None]] = {DEFAULT_FAMILY: {
    "outside": "post_outside", "inside": "post_inside", "tee": "post_tee", "cross": "post_cross", "along": None,
    "free": None}}
POSTS = FAMILY_POSTS[DEFAULT_FAMILY]
POST_PARTS = tuple(p for p in PARTS if p.startswith("post_"))

FILL_BAYS = ("wall", "wall_half")
APERTURE_PARTS = {"window": ("window",), "door": ("door", "gate"), "secret": ("secret_panel",)}
HIDDEN_PARTS = ("secret_panel",)

MATERIALS: dict[str, str] = {
    "wall": "plaster", "wall_half": "plaster", "plain_end": "plaster", "secret_panel": "plaster", "secret_leaf": "plaster",
    "backing": "rubble", "window": "timber", "door": "timber", "gate": "timber", "post_outside": "timber", "post_inside": "timber",
    "post_tee": "timber", "post_cross": "timber", "post_free": "timber", "post_along": "timber",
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

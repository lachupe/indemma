from __future__ import annotations

import json
from dataclasses import dataclass, field, replace
from fractions import Fraction
from pathlib import Path

from bake.inputs import folk
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT


def q(value) -> Fraction:
    return Fraction(str(value))


CELL = q(CELL_UNITS)
LEVEL = q(LEVEL_HEIGHT)
FOLK = folk.size_of("mannish")
STOREY = q(FOLK["storey"])
JOIST_ZONE = LEVEL - STOREY


@dataclass(frozen=True)
class RoofStandIn:
    verge: Fraction
    owner: str

    def row(self) -> dict:
        return {"owner": self.owner, "verge": float(self.verge)}


@dataclass(frozen=True)
class Measures:
    wall_depth: Fraction
    skin: Fraction
    corner: Fraction
    column: Fraction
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
    plot: tuple[Fraction, Fraction] | None = None
    trim: Fraction | None = None
    face: Fraction | None = None
    frame_share: Fraction = q("0.5")
    jetty: tuple[Fraction, Fraction] | None = None
    joist: tuple[Fraction, Fraction, Fraction] = (q(1), q("0.25"), q("0.2"))
    bracket: tuple[Fraction, Fraction] = (q(4), q("0.2"))
    between: Fraction | None = None

    @property
    def proud(self) -> Fraction:
        return max(q(0), self.corner - self.wall_depth)

    @property
    def surround_gap(self) -> Fraction:
        return self.between or self.corner


TIMBER_HOUSE = Measures(wall_depth=q(1), skin=q("0.3"), corner=q("1.3"), column=q("1.3"),
                        floor_depth=q("0.3"), ridge=q("0.5"), leaf=q("0.1"),
                        course=q("0.5"), riser=q("0.25"), tread=q("0.35"), plinth=q("0.3"), header=q("0.4"),
                        lean_min_pitch=10.0, roof=RoofStandIn(verge=q("0.5"),
                                                              owner="roof.numbers"), trim=q("0.3"), face=q("0.4"),
                        jetty=(q("0.3"), q("0.6")), between=q("0.5"))
DWARVEN_HALL = replace(TIMBER_HOUSE, between=None, corner=TIMBER_HOUSE.wall_depth, trim=None, face=None, jetty=None)
CASTLE_WALL = replace(DWARVEN_HALL)
NARROW_HOUSE = replace(TIMBER_HOUSE, between=None, corner=TIMBER_HOUSE.wall_depth, column=TIMBER_HOUSE.wall_depth,
                       plot=(q(5), q(8)), trim=q("0.3"), face=q("0.3"))
COUNTRY_HOUSE = replace(NARROW_HOUSE, plot=None, corner=q("0.8"), column=q("0.8"), between=q("0.3"))
DEFAULT_FAMILY = "timber_house"
NARROW_FAMILY = "narrow_house"
COUNTRY_FAMILY = "country_house"
JETTY_WORDS = ("none", "small", "large")


def jetty_size(m: Measures, word: str) -> Fraction:
    if word == "none":
        return q(0)
    return m.jetty[JETTY_WORDS.index(word) - 1]


@dataclass(frozen=True)
class Covering:
    key: str
    pitch: tuple[float, float]
    thick: Fraction
    eave: tuple[Fraction, Fraction]
    material: str
    eave_default: Fraction
    pitch_default: float


COVERINGS: dict[str, Covering] = {
    "thatch": Covering("thatch", (50.0, 60.0), q("0.45"), (q("0.6"), q("0.9")), "thatch", q("0.75"), 52.0),
    "shingle": Covering("shingle", (20.0, 62.0), q("0.3"), (q("0.5"), q("0.8")), "shingle", q("0.8"), 50.0),
    "slate": Covering("slate", (15.0, 50.0), q("0.3"), (q("0.3"), q("0.8")), "slate", q("0.55"), 50.0),
    "tile": Covering("tile", (38.0, 60.0), q("0.3"), (q("0.3"), q("0.8")), "tile", q("0.55"), 50.0),
    "slab": Covering("slab", (0.0, 3.0), q("0.3"), (q(0), q(0)), "stone", q(0), 1.5),
}
ROOF_FORMS: dict[str, tuple[float, float]] = {"gable": (38.0, 62.0), "low": (15.0, 25.0), "mono": (18.0, 45.0),
                                              "flat": (0.0, 3.0)}
FORM_PITCH: dict[str, float] = {"gable": 50.0, "low": 20.0, "mono": 22.0, "flat": 1.5}
DEFAULT_COVERING = "shingle"
WALK_PITCH = 25.0
ROOF_PARAPET = STOREY / 4
PARAPET_BACK = q("0.01")
ROOF_ENDS = ("gable", "half", "hip")
HALF_HIP_KNEE = 0.6
SOFFIT_BOARD = q("0.05")
FACE_PATTERNS = (
    "", "plain", "posts", "braces", "cross", "boards", "blocks", "fachwerk",
    "close_stud", "square_grid", "kopfband", "fussband", "strebe", "wilder_mann",
    "andreaskreuz_sill", "raute", "k_brace", "baluster_sill", "herringbone", "double_rail",
)
INFILLS = ("", "plaster", "plank", "clay", "mud_brick", "red_brick", "stone", "earth")
INFILL_MATERIALS = ("plaster", "plank", "clay", "mud_brick", "red_brick", "earth")
WINDOW_STYLES = ("", "plain", "shuttered", "multipane", "boarded", "bay")
PAINTS: dict[str, str] = {
    "cream": "e8dfcc", "pale_blue": "9ab4c8", "bright_blue": "4a78a8", "yellow": "d8b84c",
    "ochre": "c6943a", "green": "4e8a4e", "dark_brown": "4a3628", "black": "2b2928",
    "grime": "4e4842", "weathered": "7c7264", "white": "e8e4da", "dark_timber": "32241a",
    "terracotta": "a85640", "warm_grey": "8a857c", "sage": "8c9e7e", "warm_cream": "dfd2b8",
}
PAINTS.update(json.loads((Path(__file__).resolve().parents[2] / "data" / "house_kit" / "bree_looks.json").read_text(encoding="utf-8"))["paints"])
FACE_RELIEF = 0.04


def pitch_range(form: str, covering: str) -> tuple[float, float] | None:
    a, c = ROOF_FORMS[form]
    lo, hi = max(a, COVERINGS[covering].pitch[0]), min(c, COVERINGS[covering].pitch[1])
    return (lo, hi) if lo <= hi else None


ROOF_LOOKS: dict[str, tuple[tuple[str, str, str], ...]] = {
    NARROW_FAMILY: (("gable", "thatch", "gable"), ("gable", "thatch", "half"), ("gable", "thatch", "hip"),
                    ("gable", "shingle", "gable")),
}


def roof_covers(family: str) -> tuple[tuple[str, str], ...]:
    return tuple(dict.fromkeys((form, covering) for form, covering, _ in ROOF_LOOKS[family]))


def wears(family: str, form: str, covering: str, ends: str) -> bool:
    return family not in ROOF_LOOKS or (form, covering, ends or ROOF_ENDS[0]) in ROOF_LOOKS[family]


MEASURES: dict[str, Measures] = {DEFAULT_FAMILY: TIMBER_HOUSE, "dwarven": DWARVEN_HALL, "castle": CASTLE_WALL,
                                  NARROW_FAMILY: NARROW_HOUSE, COUNTRY_FAMILY: COUNTRY_HOUSE}
SHARED = TIMBER_HOUSE
SKIN, FLOOR_DEPTH = SHARED.skin, SHARED.floor_depth
RIDGE_SIZE, LEAF, COURSE, RISER, TREAD, PLINTH, HEADER = (SHARED.ridge, SHARED.leaf, SHARED.course, SHARED.riser, SHARED.tread,
                                                         SHARED.plinth, SHARED.header)
LEAN_MIN_PITCH = SHARED.lean_min_pitch
ROOF_STAND_IN = SHARED.roof
RIDGE_CAP = (q("0.3"), q("0.06"))
STRAW_BLOCK = 2.4
STRAW_REACH = 0.62
STRAW_SCALLOP = ((0.0, 0.0), (0.2, 0.22), (0.5, 0.3), (0.8, 0.22), (1.0, 0.0))
STRAW_LIFT = 0.12
SPAR = 0.045
SPAR_LINES = (0.24, 0.52)
STRAW_LIP = ((-0.01, 0.06), (-0.02, -0.05), (-0.09, -0.12), (-0.2, -0.1), (-0.5, 0.45))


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
    lintel: str = ""

    def adjustable(self) -> bool:
        return self.length is None

    def fits(self, width: Fraction) -> bool:
        if self.length is not None:
            return self.length == width
        return self.least < width <= self.most


TIMBER_PARTS = (
    Part("wall", "bay", q(4), variants=("block", "beam")),
    Part("wall_half", "bay", q(2), variants=("block", "beam")),
    Part("plain_end", "infill", None, least=q(0), most=q(2)),
    Part("window", "aperture", q(4), opening=Opening(q("1.6"), q("1.2"), q("3.0")), projection=(q("0.2"), q(0)),
         variants=("block", "deep")),
    Part("door", "aperture", q(4), opening=Opening(q("2.0"), q(0), q("3.0")), projection=(q("0.2"), q(0))),
    Part("gate", "aperture", q("4.4"), opening=Opening(q("2.75"), q(0), q("3.4")), projection=(q("0.2"), q(0))),
    Part("secret_panel", "aperture", q(4), opening=Opening(q("2.0"), q(0), q("3.0"))),
    Part("open_passage", "passage", None, least=q(0), most=q(10000)),
    Part("post_outside", "frame", TIMBER_HOUSE.corner),
    Part("post_inside", "frame", TIMBER_HOUSE.corner),
    Part("post_tee", "frame", TIMBER_HOUSE.corner),
    Part("post_cross", "frame", TIMBER_HOUSE.column),
)
NARROW_PARTS = tuple(p for p in TIMBER_PARTS if p.family in ("bay", "infill", "passage")) + (
    Part("window_narrow", "aperture", q("1.2"), opening=Opening(q("0.8"), q("1.2"), q("3.0")), projection=(q("0.1"), q(0))),
    Part("window_narrow_wide", "aperture", q("1.8"), opening=Opening(q("1.4"), q("1.2"), q("3.0")), projection=(q("0.1"), q(0))),
    Part("window_narrow_slit", "aperture", q("0.6"), opening=Opening(q("0.4"), q("1.6"), q("2.8")), projection=(q("0.1"), q(0))),
    Part("door_narrow", "aperture", q("1.4"), opening=Opening(q("1.2"), q(0), q("3.0")), projection=(q("0.1"), q(0))),
    Part("post_slim_outside", "frame", NARROW_HOUSE.corner),
    Part("post_slim_inside", "frame", NARROW_HOUSE.corner),
    Part("post_slim_tee", "frame", NARROW_HOUSE.corner),
    Part("post_slim_cross", "frame", NARROW_HOUSE.column),
)
COUNTRY_PARTS = tuple(p for p in TIMBER_PARTS if p.family in ("bay", "infill", "passage")) + (
    Part("window_country", "aperture", q("2.0"), opening=Opening(q("1.2"), q("1.3"), q("2.7")), projection=(q("0.1"), q(0))),
    Part("window_country_broad", "aperture", q("2.8"), opening=Opening(q("2"), q("1.3"), q("2.7")), projection=(q("0.1"), q(0))),
    Part("window_country_tiny", "aperture", q("0.9"), opening=Opening(q("0.48"), q("1.3"), q("1.8")), projection=(q("0.1"), q(0))),
    Part("window_country_slim", "aperture", q("1.2"), opening=Opening(q("0.8"), q("1.3"), q("2.7")), projection=(q("0.1"), q(0))),
    Part("door_country", "aperture", q("2.4"), opening=Opening(q("1.5"), q(0), q("2.7")), projection=(q("0.1"), q(0))),
    Part("gate_country", "aperture", q("4.0"), opening=Opening(q("2.9"), q(0), q("3.3")), projection=(q("0.1"), q(0))),
    Part("post_country_outside", "frame", COUNTRY_HOUSE.corner),
    Part("post_country_inside", "frame", COUNTRY_HOUSE.corner),
    Part("post_country_tee", "frame", COUNTRY_HOUSE.corner),
    Part("post_country_cross", "frame", COUNTRY_HOUSE.column),
)
DWARVEN_PARTS = (
    Part("ashlar", "bay", q(4)),
    Part("ashlar_half", "bay", q(2)),
    Part("ashlar_end", "infill", None, least=q(0), most=q(2)),
    Part("portal", "aperture", q(4), opening=Opening(q("2.0"), q(0), q("2.8")), projection=(q("0.5"), q(0)),
         lintel="lintel_heavy"),
    Part("lintel_heavy", "frame", q(4)),
    Part("open_passage", "passage", None, least=q(0), most=q(10000)),
    Part("pier_corner", "frame", DWARVEN_HALL.corner),
    Part("pier_inner", "frame", DWARVEN_HALL.corner),
    Part("pier_wall", "frame", DWARVEN_HALL.corner),
    Part("column", "frame", DWARVEN_HALL.column),
    Part("column_round", "frame", DWARVEN_HALL.column),
    Part("column_fluted", "frame", DWARVEN_HALL.column),
    Part("column_tree", "frame", DWARVEN_HALL.column),
    Part("column_ringed", "frame", DWARVEN_HALL.column),
    Part("rock_backing", "infill", None, least=q(0), most=q(10000)),
    Part("vault_rib", "frame", None, least=q(0), most=q(10000)),
    Part("vault_block", "frame", None, least=q(0), most=q(10000)),
    Part("slab_ceiling", "frame", None, least=q(0), most=q(10000)),
    Part("corbel_course", "frame", None, least=q(0), most=q(10000)),
    Part("vault_web", "frame", None, least=q(0), most=q(10000)),
    Part("stone_step", "frame", None, least=q(0), most=q(10000)),
    Part("stair_landing", "frame", None, least=q(0), most=q(10000)),
    Part("stair_arch", "frame", None, least=q(0), most=q(10000)),
    Part("balustrade", "frame", None, least=q(0), most=q(10000)),
)
CASTLE_PARTS = tuple(p for p in DWARVEN_PARTS if p.key not in ("rock_backing",)) + (
    Part("arrow_slit", "aperture", q(4), opening=Opening(q("0.4"), q("1.0"), q("2.8")), projection=(q("0.2"), q(0))),
    Part("gate_arch", "aperture", q("4.4"), opening=Opening(q("2.75"), q(0), q("3.4")), projection=(q("0.5"), q(0)),
         lintel="lintel_heavy"),
    Part("parapet", "frame", None, least=q(0), most=q(10000)),
    Part("merlon", "frame", None, least=q(0), most=q(10000)),
    Part("roof_walk", "frame", None, least=q(0), most=q(10000)),
)
FAMILY_PARTS: dict[str, dict[str, Part]] = {
    DEFAULT_FAMILY: {p.key: p for p in TIMBER_PARTS},
    "dwarven": {p.key: p for p in DWARVEN_PARTS},
    "castle": {p.key: p for p in CASTLE_PARTS},
    NARROW_FAMILY: {p.key: p for p in NARROW_PARTS},
    COUNTRY_FAMILY: {p.key: p for p in COUNTRY_PARTS},
}
BREAST, MERLON, CRENEL, MERLON_HIGH = q(1), q("1.2"), q("0.8"), q("0.9")
THRESHOLD_DROP = q(0)
STEPS_DROP = STOREY / 2 // RISER * RISER
FLIGHT = int(STEPS_DROP / RISER)
LANDING = 4 * TREAD
STAIR_FOOT = q(2)
CHEEK = q("0.5")
PARTS: dict[str, Part] = {key: part for family in FAMILY_PARTS.values() for key, part in family.items()}


@dataclass(frozen=True)
class Kit:
    fill: tuple[str, ...]
    apertures: dict[str, tuple[str, ...]]
    hidden: tuple[str, ...]
    posts: dict[str, str | None]
    backing: str
    end: str
    floor: str
    tread: str
    extras: tuple[str, ...] = ()


KITS: dict[str, Kit] = {
    DEFAULT_FAMILY: Kit(("wall", "wall_half"), {"window": ("window",), "door": ("door", "gate"), "secret": ("secret_panel",)},
                        ("secret_panel",), {"outside": "post_outside", "inside": "post_inside", "tee": "post_tee",
                                            "cross": "post_cross", "along": None, "free": None}, "backing", "plain_end", "floor", "stair_tread"),
    "dwarven": Kit(("ashlar", "ashlar_half"), {"door": ("portal",)}, (),
                   {"outside": "pier_corner", "inside": "pier_inner", "tee": "pier_wall", "cross": "column", "along": None,
                    "free": None}, "rock_backing", "ashlar_end", "flagstones", "stone_step"),
    "castle": Kit(("ashlar", "ashlar_half"), {"window": ("arrow_slit",), "door": ("portal", "gate_arch")}, (),
                  {"outside": "pier_corner", "inside": "pier_inner", "tee": "pier_wall", "cross": "column", "along": None,
                   "free": None}, "rock_backing", "ashlar_end", "flagstones", "stone_step"),
    NARROW_FAMILY: Kit(("wall", "wall_half"), {"window": ("window_narrow", "window_narrow_wide", "window_narrow_slit"),
                                                          "door": ("door_narrow",)}, (),
                       {"outside": "post_slim_outside", "inside": "post_slim_inside", "tee": "post_slim_tee",
                        "cross": "post_slim_cross", "along": None, "free": None}, "backing", "plain_end", "floor", "stair_tread",
                       ("window_narrow_slit",)),
}
KITS[COUNTRY_FAMILY] = replace(KITS[NARROW_FAMILY], posts={"outside": "post_country_outside", "inside": "post_country_inside",
                               "tee": "post_country_tee", "cross": "post_country_cross", "along": None, "free": None}, apertures={"window": ("window_country", "window_country_slim", "window_country_tiny", "window_country_broad"), "door": ("door_country", "gate_country")}, extras=())
COLUMNS: dict[str, str] = {"square": "column", "round": "column_round", "fluted": "column_fluted", "tree": "column_tree",
                            "ringed": "column_ringed"}
POST_PARTS = tuple(sorted({name for kit in KITS.values() for name in kit.posts.values() if name is not None}
                          | set(COLUMNS.values())))
CEILING_PARTS = ("vault_rib", "vault_block", "corbel_course", "vault_web", "slab_ceiling", "roof_walk")
VAULTS = ("barrel", "corbel", "cross")
FLOOR_PARTS = tuple(sorted({kit.floor for kit in KITS.values()}))

MATERIALS: dict[str, str] = {
    "ashlar": "stone", "ashlar_half": "stone", "ashlar_end": "stone", "portal": "stone", "lintel_heavy": "stone",
    "pier_corner": "stone", "pier_inner": "stone", "pier_wall": "stone", "column": "stone", "column_round": "stone",
    "column_fluted": "stone", "column_tree": "stone", "column_ringed": "stone", "column_band": "stone",
    "column_ring": "stone", "column_base": "stone", "column_capital": "stone", "flute": "stone",
    "root": "stone", "branch": "stone", "rock_backing": "rock", "arrow_slit": "stone", "gate_arch": "stone",
    "parapet": "stone", "merlon": "stone", "roof_walk": "lead",
    "vault_rib": "stone", "vault_block": "stone", "slab_ceiling": "stone", "corbel_course": "stone",
    "vault_web": "stone", "flagstones": "stone", "stone_step": "stone",
    "stair_landing": "stone", "stair_arch": "stone",
    "stair_tread": "oak", "base_course": "stone", "quoin": "stone", "ladder_rung": "timber", "ladder_rail": "timber", "sill_beam": "timber", "storey_course": "plaster", "joist_end": "timber", "joist_head": "timber", "jetty_bracket": "timber", "soffit": "plank", "hatch": "plank",
    "stud": "timber", "top_rail": "timber", "mid_rail": "timber", "brace": "timber", "shutter": "shutter", "mullion": "timber", "window_board": "plank", "window_pane": "glass",
    "dormer_wall": "plaster", "dormer_roof": "shingle", "dormer_window": "glass", "gable_beam": "timber", "gable_post": "timber", "bargeboard": "timber",
    "window_sill": "stone", "window_hood": "timber", "portcullis": "iron", "chimney_pot": "red_brick", "thatch_eave": "thatch_comb", "thatch_ridge": "thatch_comb", "ridge_spar": "timber",
    "bare_rafter": "timber", "bare_batten": "timber", "bare_ridge": "timber", "dark_board": "plank",
    "wall": "plaster", "wall_half": "plaster", "plain_end": "plaster", "secret_panel": "plaster", "secret_leaf": "plaster",
    "backing": "rubble", "window": "timber", "door": "timber", "gate": "timber", "post_outside": "timber", "post_inside": "timber",
    "post_tee": "timber", "post_cross": "timber",
    "window_narrow": "timber", "window_narrow_wide": "timber", "window_narrow_slit": "timber", "door_narrow": "timber", "window_country": "timber", "window_country_slim": "timber", "window_country_tiny": "timber", "window_country_broad": "timber", "door_country": "timber", "gate_country": "timber", "post_slim_outside": "timber", "post_slim_inside": "timber",
    "post_slim_tee": "timber", "post_slim_cross": "timber",
    "post_country_outside": "timber", "post_country_inside": "timber", "post_country_tee": "timber", "post_country_cross": "timber",
    "open_passage": "timber", "door_leaf": "plank", "blind_glass": "glass", "floor": "boards", "ceiling": "boards",
    "footing": "stone", "step": "stone", "threshold": "stone", "roof_plane": "shingle", "gable": "plaster",
    "ridge": "ridge", "flashing": "lead", "chimney": "stone", "chimney_cap": "stone", "porch": "boards", "post": "timber",
    "pilaster": "stone", "terrace_edge": "stone", "balustrade": "stone", "baluster": "stone", "mural_panel": "paint", "mural_frame": "stone",
    "lean_to": "shingle", "roof_parapet": "stone", "mono_wall": "plaster", "sign_board": "paint", "lamp": "iron", "furnishing": "oak", "ground": "earth",
}


def material(part: str) -> str:
    return MATERIALS.get(part, "plaster")


def surround_for(kind: str, span: Fraction, family: str = DEFAULT_FAMILY) -> Part | None:
    for key in KITS[family].apertures.get(kind, ()):
        if PARTS[key].fits(span):
            return PARTS[key]
    return None


def proud_of(family: str) -> Fraction:
    kit = KITS[family]
    names = [n for parts in kit.apertures.values() for n in parts] + list(kit.extras)
    return max([PARTS[n].projection[0] for n in names if n in PARTS], default=q(0))


def least_plot(family: str) -> Fraction:
    door = PARTS[KITS[family].apertures["door"][0]]
    return 2 * MEASURES[family].corner + door.length


def folk_door_fits(opening: Opening) -> bool:
    wide, tall = FOLK["door_wide"], FOLK["door_tall"]
    height = opening.head - opening.sill
    return q(wide[0]) <= opening.clear <= q(wide[1]) and q(tall[0]) <= height <= q(tall[1])

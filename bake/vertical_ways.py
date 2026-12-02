"""The vertical ways' opening spot, decided once in the bake (block B10 step a, FIX.606; principle 1: remove the class at its source).

A plated room's way down cuts an opening (RoomGround.HOLE_REACH round the way's pivot, kept HOLE_MARGIN inside the plate's rim). Before, the game
placed the way by its rules (RoomWays/RoomLayout) and then SEARCHED the plate for a spot that held the opening (RoomGround.hole_on_plate(),
nearest_opening()), on a plate the bake had sized without it: 791 plates held it nowhere and the way stood at the plate's middle. Now the bake
decides:

  rules_spot()    the spot the placement rules give the way (the game's rules moved here: the one implementation, the census reads it too);
  need_box()      the box that spot's opening needs, in units from the room's middle: the planes stage grows a room's flat core to hold it
                  (bake/planes_region.py stand_areas_step(): the land grows just enough, never huge);
  records()       the spot to publish per room: the rules' spot where the final plate holds it, else the nearest spot that does (the search
                  that lived in the game, here once), else the plate's middle; written beside the plate (surface.json `plates` row's
                  `openings`: {"down": [east, north, r]}, units from the room's middle, r = HOLE_REACH + HOLE_MARGIN), by write().

The game reads that record (RoomGround.opening_spot()) and never searches. Not mirrored here (the game keeps them): a hand's `place`, a way over
the ground (GroundWays), the way of a room linked to the way up under it (RoomWays.linked()), a stairwell well of two ways, off_deck_way(),
arrange()'s clearing of the two ways of a room, and RoomWays.wall_depths()' catalogue boundary and masonry (a plated room's sides are WALL_OPEN,
WALL_KIT for a city plate). Shell (cave) rooms are B10b.

Pure Python (no numpy): the planes stage, the after-planes writer and tools/vertical_ways_census.py share it.
"""
from __future__ import annotations

import gzip
import json
import math
import os
import re

# --- RoomGround, moved here from the game ----------------------------------------------------------------------------------------------
HOLE_REACH = 2.15
HOLE_MARGIN = 0.5
HOLE_STEP = 0.1
OPENING_R = HOLE_REACH + HOLE_MARGIN     # the radius of the disc a way down's opening needs on its plate
BEARINGS = 32
STUB_RADIUS = 6.0
from bake.grid import CELL_UNITS as GRID  # noqa: E402  (FIX.800: the one home; Grid.SIZE: units a cell)

# --- RoomWays and RoomLayout, mirrored ---------------------------------------------------------------------------------------------
SIZES = {"ladder": (1.4, 1.3), "rope": (1.2, 1.4), "rope_ladder": (1.4, 1.2), "trapdoor": (1.6, 1.4), "climb": (2.2, 1.3), "hole": (2.0, 2.0),
         "tree": (2.2, 2.2), "winding": (3.2, 3.2), "stairs": (1.8, 5.0), "slope": (2.4, 5.0), "water": (2.2, 2.2)}
OWN_KIND = {"ledge": "slope"}
RUNS = ("stairs", "slope")
SHORTEST_RUN, SIDE_CLEAR, LANDING = 3.4, 1.6, 1.0
WALL_KIT, WALL_NATURAL, WALL_OPEN = 1.25, 2.9, 0.3
SEAM_AT, SEAM_HALF, SEAM_DEPTH = 4.0, 0.85, 1.95
NORMALS = ((-1.0, 0.0), (0.0, 1.0), (1.0, 0.0), (0.0, -1.0))      # Grid.SIDES: west, north, east, south, each side's outward normal (east, north)
BACK_TURNS = (-90.0, 180.0, 90.0, 0.0)
SLOTS = {"nw": (0, 1), "ne": (2, 1)}
EXIT_FACING = {"up": 0.0, "down": 180.0}
STAND_LEAN, STAND_NEAR, STAND_EDGE = 4.0, 2.0, 2.5
SIDE_NAMES = ("west", "north", "east", "south")
FEATURE_WORDS = re.compile(r"\b(?:sinkholes?|wells?|holes?|pits?|shafts?|chasms?|crevices?|crevasses?|openings?)\b")   # data/vocab/room_words.json


# --- RoomGround: the plate and its opening ----------------------------------------------------------------------------------------------

def radius_toward(rim, angle):
    """PlateRim.radius_toward(): the radius toward `angle` (radians from east, counter clockwise), eased between the bearings."""
    count = len(rim)
    turns = (angle % math.tau) / (math.tau / count)
    first = int(math.floor(turns)) % count
    t = turns - math.floor(turns)
    return rim[first] + (rim[(first + 1) % count] - rim[first]) * t


def plate_from(entry, centre):
    """RoomGround.plate_from(): {"r": rim radii, "c": (east, north) of the plate's centre from the room's middle, in units}. `entry` the
    surface.json `plates` row; `centre` the room's middle in cells (the plate's own `middle` wins). A row with no rim: the stub plate."""
    radii, at = entry.get("rim", []), entry.get("c", [])
    if len(radii) == BEARINGS and len(at) == 2:
        middle = entry.get("middle", list(centre))
        return {"r": [float(x) for x in radii], "c": ((at[0] - middle[0]) * GRID, (at[1] - middle[1]) * GRID)}
    return {"r": [STUB_RADIUS] * BEARINGS, "c": (0.0, 0.0)}


def opening_on(plate, at):
    """RoomGround.opening_on(): the way's opening with its middle at `at` lies on the plate (sixteen bearings of HOLE_REACH, HOLE_MARGIN in)."""
    cx, cy = plate["c"]
    for k in range(16):
        a = math.tau * k / 16.0
        ex, ey = at[0] + math.cos(a) * HOLE_REACH - cx, at[1] + math.sin(a) * HOLE_REACH - cy
        if math.hypot(ex, ey) + HOLE_MARGIN > radius_toward(plate["r"], math.atan2(ey, ex)):
            return False
    return True


def nearest_opening(plate, spot, room, half):
    """The point nearest `spot` at which the plate holds an opening, in rings of HOLE_STEP (on a ring, the bearing nearest the plate's centre
    first); none farther than `room` from the plate's centre. `half` 1 keeps to the room's north half, -1 to its south half, 0 anywhere.
    None where none fits. (RoomGround.nearest_opening(), deleted from the game: the bake searches, once.)"""
    cx, cy = plate["c"]
    inward = math.atan2(cy - spot[1], cx - spot[0])
    reach = math.hypot(cx - spot[0], cy - spot[1]) + room
    ring = HOLE_STEP
    while ring <= reach:
        count = max(8, math.ceil(math.tau * ring / HOLE_STEP))
        for k in range(count):
            turn = math.tau * math.ceil(k * 0.5) / count * (1.0 if k % 2 == 1 else -1.0)
            p = (spot[0] + math.cos(inward + turn) * ring, spot[1] + math.sin(inward + turn) * ring)
            if half != 0.0 and p[1] * half < 0.0:
                continue
            if math.hypot(p[0] - cx, p[1] - cy) <= room + 0.0001 and opening_on(plate, p):
                return p
        ring += HOLE_STEP
    return None


def fit_on_plate(plate, spot):
    """(the spot the bake publishes, "kept" | "moved" | "nowhere"): `spot` where the plate holds the opening there; else the fitting point
    nearest it in its own half of the room (north or south of the middle), else anywhere; else the plate's centre. (RoomGround.hole_on_plate().)"""
    if opening_on(plate, spot):
        return spot, "kept"
    room = max(plate["r"]) - HOLE_REACH - HOLE_MARGIN
    fit, how = plate["c"], "nowhere"
    if room >= 0.0:
        found = nearest_opening(plate, spot, room, math.copysign(1.0, spot[1]) if spot[1] != 0.0 else 1.0)
        if found is None:
            found = nearest_opening(plate, spot, room, 0.0)
        if found is not None:
            fit, how = found, "moved"
    return fit, how


def need_box(spot):
    """(west, east, south, north) in units from the room's middle: the box the opening's disc at `spot` needs, margin included."""
    return (spot[0] - OPENING_R, spot[0] + OPENING_R, spot[1] - OPENING_R, spot[1] + OPENING_R)


def record(spot):
    """The published record of a down way's opening: [east, north, r] in units from the room's middle."""
    return [round(float(spot[0]), 2), round(float(spot[1]), 2), OPENING_R]


# --- RoomWays and RoomLayout, mirrored ---------------------------------------------------------------------------------------------

def snap(x, step=0.01):
    return round(x / step) * step


def facing_to(direction, side):
    return (EXIT_FACING[direction] - BACK_TURNS[side]) % 360.0


def place_in_corner(kind, direction, back, beside, depths):
    """RoomWays.place_in_corner(): {"at": (east, north), "size", "facing"}."""
    size = list(SIZES.get(kind, SIZES["stairs"]))
    half = GRID / 2.0
    side_depth, back_depth = depths[beside], depths[back]
    landing = LANDING if kind in RUNS else 0.0
    for _ in range(2):
        if kind in RUNS:
            size[1] = min(max(half - back_depth - landing - SIDE_CLEAR, SHORTEST_RUN), SIZES[kind][1])
        if math.isclose(back_depth, WALL_KIT) and half - side_depth - size[0] < SEAM_AT + SEAM_HALF:
            back_depth = SEAM_DEPTH
        if math.isclose(side_depth, WALL_KIT) and half - back_depth - landing - size[1] < SEAM_AT + SEAM_HALF:
            side_depth = SEAM_DEPTH
    nb, ns = NORMALS[back], NORMALS[beside]
    d_back, d_side = half - back_depth - landing - size[1] / 2.0, half - side_depth - size[0] / 2.0
    at = (nb[0] * d_back + ns[0] * d_side, nb[1] * d_back + ns[1] * d_side)
    return {"at": (snap(at[0]), snap(at[1])), "size": (snap(size[0]), snap(size[1])), "facing": facing_to(direction, back), "way": kind}


def place_against(kind, direction, side, toward, doorway, depths):
    """RoomWays.place_against(): a flight, a slope or a winding stair stands in the corner; the rest against the side. (The game's `fits()` test
    of the footprint against the walls' seams is not mirrored: the first of its two tries, off the middle where an exit or the people are, is used
    when `doorway`, else the middle.)"""
    if kind in RUNS or kind == "winding":
        return place_in_corner(kind, direction, side, toward, depths)
    size = SIZES.get(kind, SIZES["stairs"])
    half = GRID / 2.0
    along = 0.0 if not doorway else half - depths[toward] - size[0] / 2.0
    ns, nt = NORMALS[side], NORMALS[toward]
    d_side = half - depths[side] - size[1] / 2.0
    at = (ns[0] * d_side + nt[0] * along, ns[1] * d_side + nt[1] * along)
    return {"at": (snap(at[0]), snap(at[1])), "size": (snap(size[0]), snap(size[1])), "facing": facing_to(direction, side), "way": kind}


def corner_of(direction, side):
    if side in (0, 2):
        return 1
    return 2 if direction == "up" else 0


def place_in_slot(kind, direction, slot, depths, doorways):
    sides = SLOTS[slot]
    return place_in_corner(kind, direction, sides[0], sides[1], depths)


def toward_side(near, far):
    """RoomLayout.toward_side() on the two rooms' integer cells (x, y): the side of `near` facing `far` a few cells off, -1 straight over or under
    or on a diagonal or past three cells."""
    ox, oy = far[0] - near[0], far[1] - near[1]
    across, along = abs(ox), abs(oy)
    if across == along or max(across, along) > 3:
        return -1
    if across > along:
        return 2 if ox > 0 else 0
    return 1 if oy > 0 else 3


def inside_stand(placed, side, feature):
    """RoomLayout.inside_stand() for a room of open land: the spot leaning STAND_LEAN toward `side`, at the middle for a feature, the placed spot
    pulled to STAND_NEAR otherwise; kept STAND_EDGE inside the room."""
    spot = placed["at"]
    if feature:
        spot = (0.0, 0.0)
    elif 0 <= side < 4:
        spot = (NORMALS[side][0] * STAND_LEAN, NORMALS[side][1] * STAND_LEAN)
    elif math.hypot(*spot) > STAND_NEAR:
        n = math.hypot(*spot)
        spot = (spot[0] / n * STAND_NEAR, spot[1] / n * STAND_NEAR)
    keep = GRID * 0.5 - STAND_EDGE
    spot = (min(max(spot[0], -keep), keep), min(max(spot[1], -keep), keep))
    return dict(placed, at=(snap(spot[0]), snap(spot[1])))


def shorter_walk(slots, ends):
    """RoomLayout.shorter_walk(): the first slot with the shortest summed distance to `ends`."""
    best, best_walk = slots[0], math.inf
    for slot in slots:
        walk = sum(math.hypot(slot["at"][0] - e[0], slot["at"][1] - e[1]) for e in ends)
        if walk < best_walk - 0.01:
            best, best_walk = slot, walk
    return best


def hole_of(anchor):
    """RoomWays.hole(): the opening a way down cuts, as (x, z, width, depth) round its pivot at the default facing."""
    size = anchor["size"]
    back = size[1] / 2.0
    kind = anchor["way"]
    if kind == "ladder":
        return (-0.6, back - 1.0, 1.2, 1.0)
    if kind == "rope":
        return (-0.5, back - 1.1, 1.0, 1.0)
    if kind == "rope_ladder":
        return (-0.6, back - 0.9, 1.2, 0.9)
    if kind == "trapdoor":
        return (-0.55, back - 1.05, 1.1, 0.95)
    if kind == "climb":
        return (-size[0] / 2.0 + 0.2, back - 1.05, size[0] - 0.4, 1.0)
    if kind == "hole":
        return (-0.7, -0.7, 1.4, 1.4)
    if kind == "tree":
        return (-0.8, -0.8, 1.6, 1.6)
    if kind in ("stairs", "slope"):
        return (-size[0] / 2.0, -back + 0.3, size[0], size[1] - 0.3)
    return (-size[0] / 2.0, -size[1] / 2.0, size[0], size[1])


def opening_local(anchor):
    """RoomWays.hatch(anchor, "down")["center"] in the way's frame (x, z): the opening's middle at the floor."""
    x, z, w, d = hole_of(anchor)
    if anchor["way"] in ("stairs", "slope"):
        d = min(d, 1.2)
    return (x + w / 2.0, z + min(d, 1.8) / 2.0)


def turn_of(direction, anchor):
    """RoomLayout.exit_turn(): radians about +Y that bring the default facing to the way's."""
    return math.radians(EXIT_FACING[direction] - anchor["facing"])


def to_room(direction, anchor, local):
    """RoomWays.in_room(): a point (x, z) of the way's frame as (east, north) in the room's frame (z south in the game's frame)."""
    t = turn_of(direction, anchor)
    px, pz = anchor["at"][0], -anchor["at"][1]
    x = px + local[0] * math.cos(t) + local[1] * math.sin(t)
    z = pz - local[0] * math.sin(t) + local[1] * math.cos(t)
    return (x, -z)


def piece_box(direction, anchor):
    """RoomLayout.stairwell_rect(): the footprint of the way turned and boxed square, (x0, y0, x1, y1) east and north in the room's frame."""
    sx, sy = anchor["size"]
    xs, ys = [], []
    for cx, cz in ((-sx / 2.0, -sy / 2.0), (sx / 2.0, -sy / 2.0), (sx / 2.0, sy / 2.0), (-sx / 2.0, sy / 2.0)):
        e, n = to_room(direction, anchor, (cx, cz))
        xs.append(e)
        ys.append(n)
    return (min(xs), min(ys), max(xs), max(ys))


def open_sides(edges):
    """{room: set of side indexes (west, north, east, south) with an open level exit} from the edge table's rows."""
    out = {}
    for e in edges:
        if e.get("kind") == "closed" or e.get("passage") == "vertical":
            continue
        for s in "ab":
            d = e.get("dir_" + s)
            if e.get(s) and e.get("exit_" + s) and d in SIDE_NAMES:
                out.setdefault(e[s], set()).add(SIDE_NAMES.index(d))
    return out


def shell_depths(sides):
    """The depths of a shell room's four sides: a natural wall on a closed side, WALL_OPEN on a side with an open level exit."""
    out = [WALL_NATURAL] * 4
    for side in sides:
        out[side] = WALL_OPEN
    return out


# --- the rooms the rules read --------------------------------------------------------------------------------------------------------------

class Table:
    """The rooms (rectangle in cells, frame, storey, floor), their open level exits and the vertical ends, from the edge table
    (edges.json.gz's document) and the map's rooms (`names`: id -> {"name", "x", "y", "z"}; a room the table does not list stands in its cell)."""

    def __init__(self, table, names):
        self.table, self.names = table, names
        self.rect = {}          # room -> (frame, west, south, width, height, storey, floor)
        for k, row in table["world"].items():
            self.rect[k] = ("", row[0], row[1], row[2], row[3], int(row[4]), float(row[5]))
        for frame, body in table["frames"].items():
            for k, row in body["rooms"].items():
                self.rect[k] = (frame, row[0], row[1], row[2], row[3], int(row[4]), float(row[5]))
        for k, m in names.items():
            if k not in self.rect:
                self.rect[k] = ("", m["x"] - 0.5, m["y"] - 0.5, 1.0, 1.0, m["z"], 0.0)
        self.open_sides = open_sides(table["edges"])    # room -> set of side indexes with an open level exit
        self.by_frame = {}
        for k, r in self.rect.items():
            self.by_frame.setdefault((r[0], r[5]), []).append(k)

    def middle(self, k):
        _f, w, s, wd, ht, _st, _fl = self.rect[k]
        return (w + wd / 2.0, s + ht / 2.0)

    def cell(self, k):
        m = self.middle(k)
        return (math.floor(m[0] + 0.5), math.floor(m[1] + 0.5))

    def ends(self):
        """[(room, direction, far room, way kind)] of every end of a vertical edge."""
        out = []
        for e in self.table["edges"]:
            if e.get("passage") != "vertical":
                continue
            kind = OWN_KIND.get(e.get("way_kind") or "", e.get("way_kind") or "stairs")
            for s, o in (("a", "b"), ("b", "a")):
                d = e.get("dir_" + s)
                if e.get(s) in self.rect and d in ("up", "down"):
                    out.append((e[s], d, e.get(o), kind))
        return out


def depths_of(tab, k, city, shell=False):
    """The depths of a room's four sides (the unmirrored RoomWays.wall_depths(), approximated as the module says): a plated room's WALL_OPEN
    (WALL_KIT for a city plate), a shell room's WALL_NATURAL on a closed side and WALL_OPEN on a side with an open level exit."""
    if shell:
        return shell_depths(tab.open_sides.get(k, ()))
    return [WALL_KIT if city else WALL_OPEN] * 4


def place_by_rules(direction, kind, near, far, depths, doorways):
    """The way the rules place before a room's stand rules: against the side facing `far`, else in the corner slot. `near` and `far` the two
    rooms' integer cells (x, y), `far` None when the other end stands in another frame. (side, placed)."""
    side = toward_side(near, far) if far is not None else -1
    if side >= 0:
        return side, place_against(kind, direction, side, corner_of(direction, side), doorways[side], depths)
    return side, place_in_slot(kind, direction, "nw" if direction == "down" else "ne", depths, doorways)


def shell_anchor(direction, kind, near, far, sides, depths=None):
    """The anchor {"at": (east, north) from the room's middle, "size", "facing", "way"} the rules give a way up or down of a shell room (the
    shell stage cuts by it, the census reads it). `sides` the room's open sides; `depths` the sides' depths where they are not shell_depths(sides)
    (a way up under a room right over it keeps clear of the walls of both: stacked_depths()). A way to a room beside runs toward it
    (turned_toward())."""
    kind = OWN_KIND.get(kind, kind) or "stairs"
    placed = place_by_rules(direction, kind, near, far, depths or shell_depths(sides), [s in sides for s in range(4)])[1]
    return turned_toward(direction, placed, near, far)


REACH_CELLS = 2.5     # GroundWays.REACH_CELLS: how far apart (in cells, along either axis) two rooms are beside each other


def run_toward(direction, anchor, toward):
    """RoomLayout.run_toward(): how far the way's run (its foot to its head, along its frame's +z) goes along `toward` (east, north)."""
    foot, head = to_room(direction, anchor, (0.0, 0.0)), to_room(direction, anchor, (0.0, 1.0))
    return (head[0] - foot[0]) * toward[0] + (head[1] - foot[1]) * toward[1]


def turned_toward(direction, anchor, near, far):
    """RoomLayout.placed_own()'s turn (FIX.292; the user, 2026-10-25: "I think up exits should always try to lead to the room they are connected
    to"): a way to a room beside (`far` within REACH_CELLS of `near`, integer cells (x, y), not the same cell) that runs away from it is turned
    half round, the same footprint. The game keeps a baked way as the bake placed it (RoomLayout.baked()), so the bake turns it here (FIX.764:
    60837 Chasm Trail's way down ran away from 60835)."""
    if far is None:
        return anchor
    toward = (far[0] - near[0], far[1] - near[1])
    if toward == (0, 0) or max(abs(toward[0]), abs(toward[1])) > REACH_CELLS or run_toward(direction, anchor, toward) >= 0.0:
        return anchor
    return dict(anchor, facing=(anchor["facing"] + 180.0) % 360.0)


def stacked_depths(depths, above):
    """RoomLayout.placed_own(): a way up to the room right over this one is that room's way down too, so it keeps clear of the walls of both."""
    return [max(a, b) for a, b in zip(depths, above)]


def linked(partner, kind):
    """RoomWays.linked(): a way down right under the room's way up is that way seen from the top: the same place and size, a flight or a slope
    keeping its facing, any other kind turned half round, the facing squared to 90 degrees."""
    facing = partner["facing"] + (0.0 if kind in RUNS else 180.0)
    return {"at": tuple(partner["at"]), "size": (snap(partner["size"][0]), snap(partner["size"][1])),
            "facing": (math.floor(facing / 90.0 + 0.5) * 90.0) % 360.0, "way": kind}


def placed_by_rules(tab, k, direction, far, kind, depths):
    """place_by_rules() for a room of the table. (side, doorways, placed)."""
    same = far in tab.rect and tab.rect[far][0] == tab.rect[k][0]
    doorways = [s in tab.open_sides.get(k, ()) for s in range(4)]
    side, placed = place_by_rules(direction, kind, tab.cell(k), tab.cell(far) if same else None, depths, doorways)
    return side, doorways, placed


def rules_anchor(tab, k, direction, far, kind, city):
    """The anchor the rules give a plated room's way (RoomLayout.placed_ways()'s plain path on open land): its corner or the stand spot, the
    shorter walk between the two (before RoomGround found the opening a spot on the plate)."""
    side, doorways, placed = placed_by_rules(tab, k, direction, far, kind, depths_of(tab, k, city))
    feature = bool(FEATURE_WORDS.search(str(tab.names.get(k, {}).get("name", "")).lower()))
    stand = inside_stand(placed, side, feature)
    ends = [(NORMALS[s][0] * GRID / 2.0, NORMALS[s][1] * GRID / 2.0) for s in range(4) if doorways[s]]
    return stand if feature else shorter_walk([stand, placed], ends)


def rules_spot(tab, k, direction, far, kind, city):
    """The spot (east, north in units from the room's middle) the rules give a plated room's way."""
    return rules_anchor(tab, k, direction, far, kind, city)["at"]


def down_spots(tab, classes):
    """{room: (east, north)}: the rules' spot of each plated room's way down. `classes`: {room: plate class} of the rooms with a plate (a
    "city" plate's sides are WALL_KIT deep). A room with two ways down keeps the first by its far room's id."""
    out = {}
    for k, direction, far, kind in sorted(tab.ends(), key=lambda t: (t[0], str(t[2]))):
        if direction != "down" or k not in classes or k in out or k not in tab.rect:
            continue
        out[k] = rules_spot(tab, k, direction, far, kind, classes[k] == "city")
    return out


# --- the bake's two uses ----------------------------------------------------------------------------------------------------------------

def records(tab, plates):
    """{room: {"down": [east, north, r]}} for every plated room with a way down, on the final plates (surface.json's `plates`), with how each
    went: {room: "kept" | "moved" | "nowhere"}. The rules' spot where the plate holds the opening there, else fit_on_plate()'s."""
    classes = {k: p.get("class", "") for k, p in plates.items() if isinstance(p, dict) and p.get("rim")}
    out, how = {}, {}
    for k, spot in down_spots(tab, classes).items():
        plate = plate_from(plates[k], tab.middle(k))
        at, went = fit_on_plate(plate, spot)
        out[k], how[k] = {"down": record(at)}, went
    return out, how


def read_table(world_dir):
    """edges.json.gz of a world folder, parsed."""
    with gzip.open(os.path.join(world_dir, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        return json.load(handle)


def write(world_dir, names, say=print):
    """The after-planes step: every plated room's way down's opening spot, on the plates as the planes stage and the stages after it left them,
    written into surface.json beside each plate (`openings`; a plate that has none loses an old one). Returns the counts {kept, moved, nowhere}."""
    from bake.world_io import WorldFolder
    path = os.path.join(world_dir, "edges.json.gz")
    if not os.path.exists(path) or not os.path.exists(os.path.join(world_dir, "surface.json")):
        say("vertical ways: no edges.json.gz or surface.json in %s, no opening records" % world_dir)
        return {}
    world = WorldFolder(world_dir)
    doc = world.load("surface.json")
    plates = doc.get("plates") or {}
    tab = Table(read_table(world_dir), names)
    made, how = records(tab, plates)
    for k, row in plates.items():
        if isinstance(row, dict):
            row.pop("openings", None)
    for k, rec in made.items():
        plates[k]["openings"] = rec
    counts = {w: sum(1 for v in how.values() if v == w) for w in ("kept", "moved", "nowhere")}
    doc["openings"] = dict(counts, rooms=len(made))
    world.dump("surface.json", doc, end="\n", separators=(",", ":"))
    say("vertical ways: %d plated rooms' ways down: the rules' spot kept %d, moved onto the plate %d, no spot holds the opening %d" % (
        len(made), counts["kept"], counts["moved"], counts["nowhere"]))
    return counts

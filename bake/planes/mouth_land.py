"""The land at the cave mouths (FEAT.224 step C): the rock, outcrop or knoll a mouth is set into, stamped behind the side by the bake.

The edge bake decides what a cave's mouth sits in (edges.json.gz, each portal way's `portal.mouth`, src/shared/rooms/door_look.gd mouth_of():
the user's rule: a mouth is embedded in the world, in solid rock, a cliff wall, a hill or under rock, never a hole in flat ground). This
stage lays that land where the game once asked "does the land rise here?" (CaveMouth.rises()): on the cell beyond the room's side,
after the word cliffs and before the join (tools/planes_faces_stage.py), it raises

  rock_face  the rock across the whole side: a cut face on a wandering foot line, held, its back falling away, its ends easing out
             and its top broken (joins the word cliffs round it: the same line, bake/land/face_line.py);
  outcrop    a knob of rock, an ellipse warped by a noise, a steep cut front, a broken top;
  fissure    the same, narrower and taller;
  hump       a grassy knoll, the same outline, rounded, rock only round the opening (no cut, no rock paint).
  bank       nothing raised: an opening in a water room's shore, the terrace (below) cut into the shore at the water's level (lay_bank()).

A mouth never needs the cell beyond (E12, 2026-11-12). Where that cell holds another room (taken_beyond(): the plates say so), the stamp's
depth mode is the BAND: whatever the value, its body is a thin lip ON the side line between the two rooms (the sides' own band, BAND_FOOT to
BAND_DEPTH past the side, the length of the side), raised only where the neighbour's land does not already stand RISE over the cave room's
floor, never on another room's stand area or a walk; the terrace before it as for any mouth, the opening facing the cave's room. A rock
value's lip is cut rock, a hump's or a bank's earth. The side bake holds that closure side under `mouth` (the footprint, mouth_seats.json
`laid`; bake/side_pieces/side_small.py under_mouth()): one stage draws that rock.

A mouth hidden on its face (covered_on()) leaves the land, the cuts and the rock as they were: what it would change is its patch, its
footprint `hidden_laid` (bake/planes/mouth_patch.py, FIX.2069), so no reader of the baked land tells it from the hillside beside it.

Raised (land = max(land, stamp)), then a terrace before the face (terrace(), the general cut and fill a building's plinth reuses): from
the room's edge to the face's foot the land is set to the floor, cut into a slope where it stood higher, filled where lower, inside an
irregular outline (never a box), the face FACE_LEAST or more over the floor behind it, a short apron before it; a rock mouth's terrace
walls are cut rock, a knoll's earth. So where the land already stood over the floor (a natural slope) the player walks into a notch in the
hillside and meets the mouth at its back. The terrace ends in the POCKET the game's inset fills (pocket(), E13): POCKET_WIDTH across,
POCKET_DEPTH deep, its floor at the door's floor (the plate's `f`, E15), its three walls cut and BAND_HEIGHT over it, the threshold
before it clear over the opening's whole width; the seat IS the pocket's front (nothing is searched in the land). Inside the sides' band
(0 to BAND_DEPTH past the side) the neighbours' cones give way (cones(), E14). Never cut under a way, water or another room's stand area (nor steeper than CONE under its floor).
E20: the pocket is cut only on land that is nobody else's (blocked()): the own room's stand area and the own way's walk never hold it; a
water room's threshold is its water (its pocket goes up the water to where the walls stand dry); a neighbour's step INSET_HEIGHT or more
high is its back wall as it stands (the seat's `step`); else it slides back into the own cell (SLIDE_BACK) and along the side
(seats_to_try()); where no seat is free the mouth is `unlaid` with the reason (UNLAID), nothing laid, never a fault.
The foot stands FOOT_LEAST or more past the side, so the land at the room's edge (where the mouth's front goes) is the floor's; the middle
of the cell beyond stands RISE or more over it (bake/tools/verify.py verify_mouth_land(), the rule the game's CaveMouth.rises() asked). Water and its shore strip, the walks and the other rooms' stand areas are left as they are
(the masks tools/word_cliffs.py uses: the water surface, the walks' corridors, the cone off a stand area). Pure functions on arrays
(lay(), shape()) and apply() on a world folder; the seats the game sets the openings at are its own output, mouth_seats.json in the
world folder (SEATS), and the report is mouth_land.json beside word_cliffs.json."""
from __future__ import annotations

import functools
import json
import math
import os

import numpy as np

from bake.planes.walked_surface import surface_of, water_levels, water_surface
from bake.shared.land_samples import load_fine
from bake.planes import abrupt_face, building_fronts, mouth_frames, mouth_patch, mouth_relief
from bake.water import mouth_water
from bake.land import face_line
from bake.sockets import gem_fronts
from bake.edges import door_sites
from bake.shared import land_codecs, land_mask, vocab
from bake.shared.grid import FINE, UNIT, east_cells, north_cells
from bake.shared import code_ran
from bake.shared.secret_faces import covered_on
from bake.shared.noise import smoothstep, value_noise

RAISING = ("rock_face", "outcrop", "fissure", "hump")
ROCK = ("rock_face", "outcrop", "fissure")
BANK = "bank"
SEATED = RAISING + (BANK,)
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
RISE = LEVEL_HEIGHT * 0.66
LIP = 1.0
TOLERANCE = 0.1

from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402
FOOT_MID = 3.4
FOOT_SHARE = 0.4
FOOT_LEAST = 1.8
HEIGHTS = {"rock_face": 12.0, "outcrop": 8.0, "fissure": 9.0, "hump": 6.0}
CRAG = {"rock_face": 1.2, "outcrop": 1.2, "fissure": 1.2, "hump": 0.25}
HELD = 10.0
BACK = 0.75
BACK_REACH = 12.0
END = 0.3
END_SLOPE = 1.6
FRONT = 0.12
KNOLL = 0.9
OUTLINE = {
    "outcrop": (7.0, 5.5, 0.22), "fissure": (4.5, 5.5, 0.22), "hump": (9.5, 8.0, 0.12)}
CENTRE = {"outcrop": 9.2, "fissure": 9.2, "hump": 10.4}
CONE = 1.5
CONE_REACH = 16
EASE = 4
SHORE_ROCK = 1
SHORE_DRY = 2
APRON = 0.8
APRON_REACH = 14.0
POCKET_WIDTH = 2.6 + 1.0
POCKET_DEPTH = 0.6 - 0.2 + 0.25
POCKET_HALF = POCKET_WIDTH / 2.0
BODY_DEPTH = 0.6 + 1.6 + 0.5
INSET_HEIGHT = 3.3
CRAWL_KINDS = ("culvert", "burrow")
CRAWL_HEIGHT = 1.8
CRAWL_TOP = CRAWL_HEIGHT + 0.3
SLIDE_BACK = CELL / 8.0
SLIDE_STEP = 1.0
ALONG_STEP = 2.0
BAND_IN = SLIDE_BACK + 2.0
WATER_REACH = 12.0
UNLAID = {
    "water": "water before the side",
    "walk": "a walk across",
    "stand": "two stand areas meet at the line",
    "mouth": "another mouth's ground",
    "tear": "would tear the land",
    "dip": "the threshold lies below the floor",
    "land": "the room has no plate on the land",
    "under": "under the water",
    "falls": "behind a waterfall",
    "bridge": "under a bridge",
    "moves": "would move another's land",
    "flat": mouth_relief.ALONE,
    "loose": "its pocket does not hold in the bank",
}
OPEN_LOW = 0.5 - TOLERANCE
DIPS = "the threshold dips"
EDGE = 0.01
POCKET_RIM = 2.0
BODY_SPREAD = 1.8
BODY_FRONT = 4.2
BODY_WARP = 0.12
BODY_SKIRT = 0.35
BODY_SKIRT_EARTH = 0.9
BODY_ROUND = 4.0
WALK_SHARE = 0.15
CUT_LEAST = 1.5
TERRACE_WARP = 1.3
TERRACE_NARROW = 0.3
TERRACE_LEAST = 2.0
TERRACE_MARGIN = 0.4
FACE_LEAST = RISE + TOLERANCE
FACE_DEPTH = 3.0
APRON_LEN = 3.0
MOUTH_HALF = 4.0
MOUTH_IN = 2.0
PAD = 14.0
WINDOW_IN = 0.5
BANK_IN = 8.0
BANK_BACK = 1.5
BAND_FOOT = 1.5
BAND_DEPTH = 5.0
BAND_HEIGHT = LEVEL_HEIGHT
BAND_CRAG = 0.4
BAND_END = 3.0
FOOTPRINT_LIFT = 0.5
SIDES = dict(vocab.letters(4), **{letter: letter for letter in vocab.letters(4).values()})


def untried(e, values=RAISING):
    """Why mouths_of() tries no seat for the edge `e`, "" where it does."""
    if e.get("way_kind") != "portal":
        return "the way is %s, not a portal" % (e.get("way_kind") or "of no kind")
    value = (e.get("portal") or {}).get("mouth", "")
    return "" if value in values else "the portal's mouth is %s" % (value or "not set")


def mouths_of(edges, values=RAISING):
    """The mouths of an edge table (edges.json.gz's `edges`) whose value is one of `values` (the raising ones; SEATED for this stage): one per
    (room outside, side), [{key, room, side, value}]."""
    out, seen = [], set()
    for e in edges:
        p = e.get("portal") or {}
        value = p.get("mouth", "")
        face = p.get("face")
        if untried(e, values) or face not in ("a", "b"):
            continue
        letter = SIDES.get(str(e.get("dir_" + face, "")).lower())
        room = str(e.get(face, ""))
        if letter is None or not room or (room, letter) in seen:
            continue
        seen.add((room, letter))
        hand = p.get("hand_front") or {}
        out.append(dict({"key": e.get("key", ""), "room": room, "side": letter, "value": value, "ground": mouth_water.own_class(e, face)},
                        **({"hand": hand} if hand.get("inside") else {}),
                        **({"along": float(hand["along"])} if "along" in hand else {}),
                        **({"hidden": True} if covered_on(e, face) else {})))
    return out


def hidden_places(edges):
    """{(room, side letter)} of the cave ways hidden on their face (covered_on()): the mouths of this stage and the cave ways it seats no
    mouth for (a rock or a pocket stands there once found)."""
    from bake.planes import mouth_choice
    places = {(m["room"], m["side"]) for m in mouths_of(edges, SEATED) if m.get("hidden")}
    for key, edge, portal in mouth_choice.ways_in(edges):
        room, name = key.split(":", 1)
        if name in SIDES and mouth_choice.is_cave(portal) and covered_on(edge, portal.get("face")):
            places.add((room, SIDES[name]))
    return places


def shown_doors(doors, edges):
    """`doors` (bake/edges/door_sites.py doors_of()) less those of hidden_places(): the land's own passes hold no threshold there, the
    hillside stays as if there were no way (FIX.2069); the threshold is part of the way's patch (hidden_thresholds())."""
    hidden = hidden_places(edges)
    return [d for d in doors if (str(d["room"]), SIDES.get(d["side"], d["side"])) not in hidden]


def hidden_thresholds(shape, box, doors, places, rooms_doc, threshold):
    """{(room, side letter): (window, hold(fine))} of the doors of `places` (hidden_places()): what `threshold(fine, door)` holds there."""
    out = {}
    for d in doors or ():
        place = (str(d["room"]), SIDES.get(d["side"], d["side"]))
        if place not in places:
            continue
        for _d, _floor, win, _weight in door_sites.thresholds(shape, box, [d], rooms_doc):
            out[place] = (win, functools.partial(threshold, door=d))
    return out


def doorway_patches(fine, holds, mouths):
    """{"room:side": patch} of the hidden doors of `holds` that no mouth of `mouths` carries: the threshold alone (bake/planes/mouth_patch.py)."""
    names = vocab.names(4)
    own = {(m["room"], m["side"]) for m in mouths}
    out = {}
    for (room, letter), (win, hold) in sorted(holds.items()):
        if (room, letter) in own:
            continue
        apart = mouth_patch.Window(win, fine, None, None)
        hold(fine)
        patch = apart.patch()
        if patch:
            out["%s:%s" % (room, names[letter])] = patch
    return out


def up_bank_mouths(sites):
    """The ways up out of a river into a cave (mouth_water.up_banks(), FIX.636: the bank side and the sill the instance rules gave them) as
    bank mouths of this stage (FIX.645): each is tried as a bank mouth on its side, its terrace and pocket cut into the bank at its SILL over
    the water (mouth_floor()), where the land behind stands a face over that sill (lay_bank() `up`); where none does, or the pocket does not
    hold, nothing is laid and the game draws the rock at the water (mouth_choice `water_rock`, BankMouth). [{key, room, side, value, ground,
    sill, up}], the key "room:up"."""
    out = []
    for up, bank in mouth_water.up_banks(sites).items():
        letter = SIDES.get(str(bank.get("side", "")))
        if letter in ("n", "e", "s", "w"):
            out.append({"key": up, "room": up.rsplit(":", 1)[0], "side": letter, "value": BANK, "ground": "water",
                        "sill": float(bank.get("sill", 0.0)), "up": True})
    return out


def seated_mouths(edges, sites, doc=None):
    """THE mouths this stage seats: the edges' raising and bank mouths (mouths_of(SEATED)) and the ways up out of a river (up_bank_mouths());
    with `doc` (mouth_seats.json as laid) the mouths its check holds (checked_mouths()). apply() lays these and --verify checks these."""
    mouths = mouths_of(edges, SEATED) + up_bank_mouths(sites)
    return mouths if doc is None else checked_mouths(mouths, doc)


def world_mouths(world, edges, doc=None):
    """seated_mouths() of a baked world folder (bake/world_io.as_folder(): its sites.json, none where missing): the readers' one call."""
    return seated_mouths(edges, world.load("sites.json") if world.exists("sites.json") else None, doc)


def checked_mouths(mouths, doc):
    """The mouths of `mouths` the mouths' check holds (bake/planes/mouth_faults.py, laid_check()): every edge's; a way up out of a river only
    where its seat was laid (`doc` seats): one with none is the rock at the water, no mouth of the land's (up_bank_mouths())."""
    names = vocab.names(4)
    seats = doc.get("seats") or {}
    return [m for m in mouths if not m.get("up") or "%s:%s" % (m["room"], names[m["side"]]) in seats]


def mouth_floor(m, plate):
    """The floor the mouth `m` is cut at: its door's floor (door_floor()), and a way up out of a river's sill over it (its water, FIX.645)."""
    return door_floor(plate) + float(m.get("sill", 0.0))


def crawl_ways(sites):
    """The way keys of the crawl size (CRAWL_KINDS) in a sites.json document (bake/planes/sites.py: each space's sites and their entrances, the
    entrance's `way` the edge key), a set; empty without one. One rule: the crawl opening is the site's culvert or burrow."""
    out = set()
    for site_rows in ((sites or {}).get("sites") or {}).values():
        for site in site_rows or ():
            for entrance in site.get("entrances") or ():
                if entrance.get("kind") in CRAWL_KINDS and entrance.get("way"):
                    out.add(str(entrance["way"]))
    return out


def top_of(crawl):
    """Units over the door's floor a pocket's walls and face stand, and the least a neighbour's step must stand to be its back wall:
    (CRAWL_TOP, CRAWL_TOP) for a crawl opening, else (BAND_HEIGHT, INSET_HEIGHT)."""
    return (CRAWL_TOP, CRAWL_TOP) if crawl else (BAND_HEIGHT, INSET_HEIGHT)


def seed_of(key):
    """Two offsets for the outline's noise, from the edge key (the same mouth, the same knob, bake after bake)."""
    h = 2166136261
    for ch in str(key):
        h = ((h ^ ord(ch)) * 16777619) & 0xFFFFFFFF
    return (h & 0xFFFF) / 97.0, ((h >> 16) & 0xFFFF) / 89.0


def middle(plate):
    """The middle of the room's rectangle (cells) the mouth's side lines are drawn from: the room's rectangle as the map draws it (the game's
    MapLayout.rect_of(), ModelFooting.seat_point()), `part` units across. The planes stage records it as the plate's `middle` wherever it
    moves the plate's point `c` off it (bake/planes/planes_faces.py: to the middle of the room's core, up to 5/16 cell off where a portal's face
    clips one side); a half-cell snap of such a `c` took the wrong half cell and stood the pocket 8 units off the game's mouth (120965 N,
    2212 S, 110231 N, FIX.511). A plate without `middle` has its `c` at its rectangle's middle on a fine point, a sixteenth of a cell off
    (8859 at 474.0625, its cell's middle 474.0), the rectangle's edges on half cells: the snap finds it (framed from `c` itself, the side
    line fell on a row of points and the pocket held one column, a unit off the game's inset, re-check 2026-11-12)."""
    if plate.get("middle") is not None:
        return float(plate["middle"][0]), float(plate["middle"][1])
    cx, cy = plate["c"][:2]
    pw, ph = (plate.get("part") or [CELL, CELL])[:2]
    out = []
    for c, size in ((float(cx), pw / CELL), (float(cy), ph / CELL)):
        out.append(math.floor((c - size / 2.0) * 2.0 + 0.5) / 2.0 + size / 2.0)
    return out[0], out[1]


def door_floor(plate):
    """The door's floor (the floor every mouth's terrace, pocket and threshold are cut to, E15): the plate's plane at its cell's middle
    (middle()), which is the room's floor the game stands the piece at (heights.json `floor`, ModelFooting.door_floor()). The plate's `f`
    is the plane at its point `c`: on a tilted plate a few units off the middle the two part (119157 E 0.9, the bake re-check)."""
    mx, my = middle(plate)
    cx, cy = plate["c"][:2]
    gx, gy = (plate.get("tilt") or [0.0, 0.0])[:2]
    return float(plate["f"]) + gx * (mx - float(cx)) * CELL + gy * (my - float(cy)) * CELL


def frame(plate, letter, ex, ny):
    """(out, along, side half length) in units: how far past the room's side (negative: inside), how far along it from its middle, at the
    points (ex, ny in cells). The room is the plate's: its cell's middle (middle()), size `part` (units)."""
    cx, cy = middle(plate)
    pw, ph = (plate.get("part") or [CELL, CELL])[:2]
    if letter == "e":
        return (ex - cx) * CELL - pw / 2.0, (ny - cy) * CELL, ph / 2.0
    if letter == "w":
        return -(ex - cx) * CELL - pw / 2.0, (ny - cy) * CELL, ph / 2.0
    if letter == "n":
        return (ny - cy) * CELL - ph / 2.0, (ex - cx) * CELL, pw / 2.0
    return -(ny - cy) * CELL - ph / 2.0, (ex - cx) * CELL, pw / 2.0


def floor_at(plate, letter, ex, ny):
    """The room's floor plane (the plate's floor and tilt) at the points of its side `letter`: on the side's line, clamped to the room."""
    cx, cy = plate["c"]
    pw, ph = (plate.get("part") or [CELL, CELL])[:2]
    gx, gy = (plate.get("tilt") or [0.0, 0.0])[:2]
    if letter in "ns":
        px = np.clip((ex - cx) * CELL, -pw / 2.0, pw / 2.0)
        py = np.full_like(np.asarray(ex, np.float64), (ph / 2.0) if letter == "n" else -ph / 2.0)
    else:
        px = np.full_like(np.asarray(ex, np.float64), (pw / 2.0) if letter == "e" else -pw / 2.0)
        py = np.clip((ny - cy) * CELL, -ph / 2.0, ph / 2.0)
    return float(plate["f"]) + gx * px + gy * py


def foot_at(letter, ex, ny):
    """The foot line past the side, in units, on the natural face line (bake/land/face_line.py: the one line the word cliffs and the sides
    round the corner read too), kept FOOT_LEAST or more from the side."""
    return np.maximum(FOOT_MID + FOOT_SHARE * face_line.toward(ex * CELL, ny * CELL, letter), FOOT_LEAST)


def shape(value, key, out, along, run, hgt_scale=1.0, ex=None, ny=None, letter="n", band=False):
    """(lift, phi) over the room's floor at points (out, along in units from the side and its middle): the stamp's height, and a field
    that is positive inside it and zero on its foot (the cut crosses there). `run`: the side's length. `band`: the depth mode where the cell
    beyond is another room's (E12): for every value a lip on the side line, BAND_FOOT to BAND_DEPTH past it along the whole side. Pure."""
    sa, sb = seed_of(key)
    top = (value_noise(out / 6.0 + sa, along / 6.0 + sb) - 0.5) * 2.0
    if band:
        rise = out - BAND_FOOT
        phi = np.minimum(np.minimum(rise, BAND_DEPTH - out), run / 2.0 + BAND_END - np.abs(along))
        s = along + run / 2.0
        taper = smoothstep(-BAND_END, 0.0, s) * (1.0 - smoothstep(run, run + BAND_END, s))
        held = smoothstep(0.0, 1.0, rise) * (1.0 - smoothstep(BAND_DEPTH - BAND_FOOT - 1.5, BAND_DEPTH - BAND_FOOT, rise))
        lift = np.where(rise > 0.0, (BAND_HEIGHT * hgt_scale + BAND_CRAG * top) * taper * held, 0.0)
        return np.maximum(lift, 0.0), phi
    crag = CRAG[value] * top
    height = HEIGHTS[value] * hgt_scale
    if value == "rock_face":
        phi = out - foot_at(letter, ex, ny)
        s = along + run / 2.0
        e = max(END * run, END_SLOPE * height, 4.0)
        taper = smoothstep(-e, 0.0, s) * (1.0 - smoothstep(run, run + e, s))
        held = np.maximum(height - BACK * np.maximum(phi - HELD, 0.0), 0.0)
        lift = np.where(phi > 0.0, (held + crag) * taper * smoothstep(0.0, 1.0, phi), 0.0)
        return np.maximum(lift, 0.0), phi
    a_ax, o_ax, warp_by = OUTLINE[value]
    a_ax = min(a_ax, run * 0.9)
    warp = 1.0 + warp_by * (value_noise(out / 9.0 + sb, along / 9.0 + sa) * 2.0 - 1.0)
    r = np.hypot(along / a_ax, (out - CENTRE[value]) / o_ax) * warp
    phi = (1.0 - r) * o_ax
    phi = np.where(out < FOOT_LEAST, -1.0, phi)
    inner = 1.0 - r
    if value == "hump":
        lift = (height + crag) * smoothstep(0.0, 1.0, inner / KNOLL)
        skirt = -APRON * np.clip(-phi, 0.0, APRON_REACH)
        return np.where(phi > 0.0, np.maximum(lift, 0.0), skirt), phi
    else:
        lift = (height + crag) * np.clip(inner / FRONT, 0.0, 1.0)
    return np.where(phi > 0.0, np.maximum(lift, 0.0), 0.0), phi


def terrace(land, ex, ny, seat, facing, floor, width, depth, key, keep=None, least=None, most=None, face_least=FACE_LEAST,
            narrowest=TERRACE_LEAST):
    """Cut and fill a level terrace into a slope: (new land, psi). Nothing cave-specific: a mouth's notch (lay()) and later a building's plinth
    against a hillside use it alike. `land`: a window of the land (units), `ex`, `ny`: its points in cells; `seat`: (x, y) in cells, the
    middle of the terrace's back, where the entrance stands; `facing`: (dx, dy), the way it faces, out of the slope toward the open side;
    `floor`: the level (a number or a field like `land`); `width`, `depth`: units across, and from the back to the open end.
    Inside (psi > 0: units to its outline) the land is set to the floor, cut where higher and filled where lower; its outline wanders (each
    flank its own noise seeded by `key`, the back and open end too: never a box), narrowing toward the back. Behind the back the uphill face
    stands `face_least` or more over the floor for FACE_DEPTH units across the terrace's width; before the open end a short apron eases the
    land from the floor to its own over APRON_LEN. `keep`: points never touched (ways, water, stand areas); `least`, `most`: fields the
    land is never cut under or filled over (another room's floor and its cone). `narrowest`: its least half width over its whole depth
    (a mouth's frame's and a margin, mouth_frames.planned_half()): no wander cuts inside it, nor its back or open end there. Pure."""
    sa, sb = seed_of(key)
    fx, fy = facing
    norm = math.hypot(fx, fy) or 1.0
    fx, fy = fx / norm, fy / norm
    dx, dy = (ex - seat[0]) * CELL, (ny - seat[1]) * CELL
    u = dx * fx + dy * fy
    v = dx * fy - dy * fx
    left = value_noise(u / 3.0 + sb + 31.0, v / 3.0 + sa) * 2.0 - 1.0
    right = value_noise(u / 3.0 + sa + 57.0, v / 3.0 + sb) * 2.0 - 1.0
    ends = value_noise(v / 2.5 + sa + 83.0, sb) * 2.0 - 1.0
    half = width / 2.0 * (1.0 - TERRACE_NARROW * np.clip(1.0 - u / max(depth, 1e-6), 0.0, 1.0))
    half = np.maximum(half + TERRACE_WARP * np.where(v >= 0.0, left, right), narrowest)
    back = TERRACE_WARP * 0.3 * ends
    opened = depth * (1.0 + 0.15 * ends)
    within = np.abs(v) < narrowest
    back, opened = np.where(within, np.minimum(back, 0.0), back), np.where(within, np.maximum(opened, depth + EDGE), opened)
    psi = np.minimum(np.minimum(half - np.abs(v), u - back), opened - u)
    floor = np.broadcast_to(np.asarray(floor, np.float64), land.shape)
    free = np.ones(land.shape, bool) if keep is None else ~keep
    lo = floor if least is None else np.maximum(floor, np.minimum(land, least))
    level = np.where(psi > 0.0, lo, land)
    if most is not None:
        level = np.where(psi > 0.0, np.minimum(level, np.maximum(most, lo)), level)
    across = np.abs(v) <= half
    face = across & (u <= back) & (u > back - FACE_DEPTH)
    up = floor + face_least if most is None else np.minimum(floor + face_least, np.maximum(most, land))
    level = np.where(face, np.maximum(level, up), level)
    t = np.clip((u - opened) / APRON_LEN, 0.0, 1.0)
    apron = across & (u > opened) & (t < 1.0)
    eased = land + (lo - land) * (1.0 - smoothstep(0.0, 1.0, t))
    level = np.where(apron, eased, level)
    return np.where(free, level, land), psi


def foot_of(value, key, plate, letter, run, band=False):
    """Units past the side's middle where the stamp's face first rises (shape()'s phi crosses 0), on the middle line; None for none."""
    us = np.arange(0.0, 24.0, 0.1)
    cx, cy = middle(plate)
    pw, ph = (plate.get("part") or [CELL, CELL])[:2]
    sx, sy = {"e": (1, 0), "w": (-1, 0), "n": (0, 1), "s": (0, -1)}[letter]
    half = (pw if letter in "ew" else ph) / 2.0
    ex, ny = cx + sx * (half + us) / CELL, cy + sy * (half + us) / CELL
    _lift, phi = shape(value, key, us, np.zeros_like(us), run, ex=ex, ny=ny, letter=letter, band=band)
    rising = np.nonzero(phi > 0.0)[0]
    return float(us[rising[0]]) if rising.size else None


def body_lift(u, v, top, crag, key, earth=False, snug=None):
    """The body a pocket is cut into (E21 rule 3), over points `u` (units before the pocket's front, behind it negative) and `v` (across):
    (height over the floor, weight 0..1). A round outline (each its own warp, seeded by `key`: never a straight line) wide and deep enough
    that the pocket's walls and face (POCKET_HALF + POCKET_RIM either side, POCKET_DEPTH + FACE_DEPTH behind the front) lie wholly inside,
    `top` and up to `crag` more over the floor there, and a skirt round it (BODY_SKIRT of its radius; an earth knoll's wider) over which its
    weight falls to 0. `snug` (half, deep): only as big as the opening needs (the user, 2026-11-17, 2718 W: "still quite massive"; 118877
    E: "still too massive"): the frame's half width and POCKET_RIM either side, its depth (mouth_frames.fill_of()) and FACE_DEPTH behind
    the front, a rounded box (BODY_ROUND) with no BODY_SPREAD, its front where the old body's stood. Pure."""
    sa, sb = seed_of(key)
    wa, wd = POCKET_HALF + POCKET_RIM, BODY_DEPTH + FACE_DEPTH
    front = BODY_FRONT - wd / 2.0
    if snug:
        wa, wd = max(float(snug[0]), POCKET_HALF) + POCKET_RIM, float(snug[1]) + FACE_DEPTH
    centre = -wd / 2.0
    a = wa if snug else wa * BODY_SPREAD
    b = np.where(u > centre, front + wd / 2.0, wd / 2.0 * (1.0 if snug else BODY_SPREAD))
    warp = 1.0 + BODY_WARP * (value_noise(u / 4.0 + sa + 11.0, v / 4.0 + sb) * 2.0 - 1.0)
    p = np.where(u > centre, 2.0, BODY_ROUND if snug else 2.0)
    r = (np.abs(v / a) ** p + np.abs((u - centre) / b) ** p) ** (1.0 / p) * warp
    skirt = BODY_SKIRT_EARTH if earth else BODY_SKIRT
    weight = 1.0 - smoothstep(1.0, 1.0 + skirt, r)
    height = top + 2.0 * TOLERANCE + crag * value_noise(u / 3.0 + sb + 5.0, v / 3.0 + sa)
    return height, weight


MOUND_FRONT = ALONG_STEP - POCKET_DEPTH
MOUND_SLOPE = APRON
MOUND_ROUND = 1.46
MOUND_SKIRT = 6.0
MOUND_BACK = 6.5
MOUND_FRONT_CAP = 0.05


def mound_lift(u, v, top, crag, key, half, clear=None):
    """The ONE mound round a bare opening (the user, 2026-11-10: a cave mouth is a hill or rock facing the exit, never a stone ring), over
    points `u` (units before the pocket's front, behind it negative) and `v` (across): (height over the floor, weight 1). A dome, not a box:
    its top (`top` and up to `crag` more, the half floats' room) is an ELLIPSE (MOUND_BACK either side of its middle, the face's width and
    POCKET_RIM across) that covers the opening and the face's floor row; the land falls from it by a cosine bell, no ridge line, over
    MOUND_SKIRT units, and on below the floor at MOUND_SLOPE (the land round it is built up to it, never cut). BEFORE the face
    (u > MOUND_FRONT) the land beside the trough is held under the opening's top (`clear`, CLEAR) and falls toward the room (a smoothstep to the
    floor, nowhere steeper than MOUND_SLOPE): nothing beside the door stands higher than its top and hides it from the approach. Pure."""
    sa, sb = seed_of(key)
    clear = float(top) - 0.3 if clear is None else float(clear)
    wa = max(float(half), POCKET_HALF) + POCKET_RIM
    mid = MOUND_FRONT - ALONG_STEP
    pf = ALONG_STEP * MOUND_ROUND
    pb = MOUND_BACK
    pv = wa * MOUND_ROUND
    rho = np.maximum(np.hypot((u - mid) / np.where(u > mid, pf, pb), v / pv), 1e-9)
    t = np.clip((1.0 - 1.0 / rho) * np.hypot(u - mid, v) / MOUND_SKIRT, 0.0, 1.0)
    full = float(top) + 2.0 * TOLERANCE
    dome = full * 0.5 * (1.0 + np.cos(np.pi * t))
    out = np.maximum((1.0 - 1.0 / rho) * np.hypot(u - mid, v) - MOUND_SKIRT, 0.0)
    dome = np.where(t >= 1.0, -MOUND_SLOPE * out, dome)
    run = 1.5 * (clear - MOUND_FRONT_CAP) / MOUND_SLOPE
    x = np.maximum(u - MOUND_FRONT, 0.0)
    fall = (clear - MOUND_FRONT_CAP) * (1.0 - smoothstep(0.0, 1.0, x / run)) - MOUND_SLOPE * np.maximum(x - run, 0.0)
    dome = dome + np.where(dome > 0.0, crag * value_noise(u / 3.0 + sb + 5.0, v / 3.0 + sa) * np.minimum(dome / full, 1.0), 0.0)
    height = np.where(u > MOUND_FRONT, np.minimum(dome, fall), dome)
    return height, (height > -40.0).astype(np.float64)


KNOLL_RIM = 1.0
KNOLL_MIDDLE = 0.5
KNOLL_STEEP = 1.4
KNOLL_FACE = 0.5
KNOLL_WARP = 0.2
KNOLL_SPILL = 3.0
KNOLL_LONG = 1.25
KNOLL_BUMPS = 0.12
KNOLL_BUMP_SIZE = 5.0


def knoll_across():
    """Units from a hill's middle to its foot across the side, KNOLL_WARP's widest included: the free cell beyond's half and KNOLL_SPILL
    (ADR 0401: the hill stands in the free cell, never on a neighbour's)."""
    return (CELL / 2.0 + KNOLL_SPILL) / (1.0 + KNOLL_WARP)


def knoll_rise(half):
    """The hill's crown over the walls' height: the dome (1 - q^2)^2 still stands the walls' full height at the frame's `half` and
    KNOLL_RIM across (or the pocket's half and a row), with its foot at knoll_across()."""
    wa = max(float(half) + KNOLL_RIM, POCKET_HALF + ALONG_STEP)
    return 1.0 / (1.0 - (wa / knoll_across()) ** 2) ** 2


def knoll_lift(u, v, top, crag, key, half):
    """The natural hill a cave's way is set into on flat land where the cell beyond is free (ADR 0401; FIX.1173; MAPEDIT.574, the user on
    12836 S: "There got to be a hill, at least small one"), over points `u` (units before the pocket's front, behind it negative) and `v`
    (across): (height over the floor, weight 1). An oval dome falling as (1 - q^2)^2 from its middle KNOLL_MIDDLE behind the pocket's
    front: a round crown, a concave foot and no level top or straight flank anywhere (the FEAT.305 knoll read as a trapezoid block: a
    level crest at the walls' height and a cosine skirt). Its foot lies knoll_across() to either side and KNOLL_LONG as far behind, so
    the hill stays in the free cell; its crown knoll_rise() times the walls' height `top`, so the walls stand their full height round the
    pocket. Its foot wanders by KNOLL_WARP noise by direction, broad KNOLL_BUMPS swell and sink its flanks and `crag` breaks its crown;
    before the face (u > 0) it falls KNOLL_FACE as far. Past its foot the land is left as it is (negative). Pure."""
    sa, sb = seed_of(key)
    full = float(top) + 2.0 * TOLERANCE
    peak = knoll_rise(half) * full
    across = knoll_across()
    du = u + KNOLL_MIDDLE
    angle = np.arctan2(v, du)
    warp = 1.0 + KNOLL_WARP * value_noise(np.cos(angle) * 1.7 + sa, np.sin(angle) * 1.7 + sb)
    long = np.where(u > 0.0, KNOLL_FACE, KNOLL_LONG)
    q = np.hypot(du / long, v) / (across * warp)
    r = np.clip(q, 0.0, 1.0)
    dome = (1.0 - r * r) ** 2
    bumps = KNOLL_BUMPS * (value_noise(u / KNOLL_BUMP_SIZE + sb + 2.3, v / KNOLL_BUMP_SIZE + sa + 7.1) - 0.5) * 2.0
    near = peak * dome >= full
    height = peak * dome * (1.0 + np.where(near, np.maximum(bumps, 0.0), bumps) * (1.0 - dome))
    height = height + crag * value_noise(u / 3.0 + sb + 5.0, v / 3.0 + sa) * dome
    height = np.where(near, np.maximum(height, full), height)
    height = np.where(q >= 1.0, -KNOLL_STEEP * (q - 1.0) * across, height)
    return height, np.ones(np.shape(height))


def pocket(land, ex, ny, seat, facing, floor, reach, keep=None, least=None, most=None, top=BAND_HEIGHT, key="", crag=0.0, earth=False,
           half=POCKET_HALF, snug=None, mound=False, knoll=False):
    """The pocket the game's inset fills, cut at a terrace's back (E13): (new land, wall, area), `wall` a field positive in the walls and
    negative in the pocket and before it (its crossings are the cuts), `area` the points it set (its footprint). `seat`: (x, y) in cells, the middle of the pocket's front line, which
    IS the seat; `facing`: (dx, dy) out of the face toward the open side; `floor`: the door's floor; `reach`: units before the front over
    which the threshold is cleared. The pocket is cut into a BODY, never raised as one (E21 rule 3): where the land round it stands lower
    than the opening's `top` (BAND_HEIGHT; a neighbour's step's height where that step is the back wall, E20), the body (body_lift(): a
    round outline seeded by `key`, `crag` on its top, an `earth` knoll's skirt wider) is raised there first, easing into the land round it;
    then inside (POCKET_WIDTH across, POCKET_DEPTH deep behind the front) and over the threshold before it (the opening's whole width, not
    only the middle line; `half`: the frame's half width where wider) the land is cut to the floor; the body never stands before the
    frame's width (its skirt reached 4.2 units into the room, a ridge 2.5 high before 2783 W's opening); `snug`: body_lift()'s; `knoll`: a
    hillside way's small hill (knoll_lift()) in place of the body. `keep`
    never touched; `least`, `most` as terrace(). Pure."""
    fx, fy = facing
    norm = math.hypot(fx, fy) or 1.0
    fx, fy = fx / norm, fy / norm
    dx, dy = (ex - seat[0]) * CELL, (ny - seat[1]) * CELL
    u = dx * fx + dy * fy
    v = dx * fy - dy * fx
    av = np.abs(v)
    inside = (av < POCKET_HALF) & (u <= 0.0) & (u > -POCKET_DEPTH)
    threshold = (av < max(POCKET_HALF, half)) & (u > 0.0) & (u <= reach)
    back = -u - POCKET_DEPTH + EDGE
    wall = np.where(av < POCKET_HALF, np.where(u > 0.0, back, np.maximum(av - POCKET_HALF + EDGE, back)),
                    np.minimum(EDGE - u, np.maximum(np.maximum(av - POCKET_HALF + EDGE, u), back)))
    near = (av <= POCKET_HALF + POCKET_RIM) & (u > -(POCKET_DEPTH + FACE_DEPTH))
    wall = np.where(near, wall, -1.0)
    floor = np.broadcast_to(np.asarray(floor, np.float64), land.shape)
    if knoll:
        height, weight = knoll_lift(u, v, top, crag, key, half)
    elif mound:
        height, weight = mound_lift(u, v, top, crag, key, half)
    else:
        height, weight = body_lift(u, v, top, crag, key, earth, snug)
    body = land + (floor + height - land) * weight
    if most is not None:
        body = np.minimum(body, np.maximum(most, land))
    raised = (weight > 0.0) & (body > land + 0.05) & ~((av < max(POCKET_HALF, half)) & (u > 0.0))
    level = np.where(raised, body, land)
    lo = floor if least is None else np.maximum(floor, np.minimum(land, least))
    level = np.where(inside | threshold, lo, level)
    free = np.ones(land.shape, bool) if keep is None else ~keep
    level = blunt(np.where(free, level, land), land, raised & free & ~(inside | threshold | (wall > 0.0)))
    return level, wall, inside | threshold | (raised & free)


def rim_most(value, band=False, crawl=False):
    """(up, down): the most a mouth's footprint may stand over the land beside it (the opening's face: its top and the crag) and the land
    beside it over the footprint (the face the mouth is cut into: the stamp's own height and crag; a lip's, a bank's: an outcrop's) (E21
    rule 1: a mouth never makes a cliff of its own)."""
    top, _least = top_of(crawl)
    crag = CRAG.get(value, BAND_CRAG)
    face = HEIGHTS.get(value, HEIGHTS["outcrop"]) + CRAG.get(value, CRAG["outcrop"])
    return top + crag + TOLERANCE, face + TOLERANCE


def regions(out, along, seat):
    """The parts of the pocket at `seat` (units past the side, or [out, along]: its front's middle) on points (`out`, `along` in units from
    the side and its middle): (threshold, inside, back, flank) masks: the threshold from MOUTH_IN inside the room to the front over the
    opening's width, the pocket, the first points behind its back across it, the first beside it on each line along it. Pure."""
    seat, at = (float(seat[0]), float(seat[1])) if isinstance(seat, (list, tuple)) else (float(seat), 0.0)
    step = CELL / 8.0
    a = np.abs(along - at)
    across = a < POCKET_HALF
    thr = across & (out >= min(-MOUTH_IN, seat - MOUTH_IN)) & (out < seat)
    inside = across & (out >= seat) & (out < seat + POCKET_DEPTH)
    back = across & (out >= seat + POCKET_DEPTH) & (out < seat + POCKET_DEPTH + step)
    flank = (a >= POCKET_HALF) & (a < POCKET_HALF + step) & (out >= seat) & (out < seat + max(POCKET_DEPTH, step))
    return thr, inside, back, flank


def flank_front(out, along, seat, half):
    """The points before a frame `half` units half wide at `seat` (as regions()' threshold, over the frame's width). Pure."""
    seat, at = (float(seat[0]), float(seat[1])) if isinstance(seat, (list, tuple)) else (float(seat), 0.0)
    return (np.abs(along - at) < half) & (out >= min(-MOUTH_IN, seat - MOUTH_IN)) & (out < seat)


def stand_depth(plate, letter, core, box):
    """Units inside the side `letter` at which the room's own stand area `core` (c0, c1, d0, d1) begins, None for a room without one and
    for a room of water (its way in is its water): the ground between an opening there and that depth is the way in. Pure."""
    if core is None or plate.get("water") is not None:
        return None
    c0, c1, d0, d1 = core
    jj, ii = np.mgrid[d0:d1, c0:c1]
    out, _along, _run = frame(plate, letter, east_cells(box, ii), north_cells(box, jj))
    return max(0.0, -float(out.max()))


def bar_before(out, along, over, seat, depth, half=POCKET_HALF):
    """(units inside the side, height over the floor) of the bar on the way in from the opening at `seat` to the room's stand area `depth`
    units inside the side (stand_depth()): the farthest point and the most of the land (`over`: minus the door's floor) past LIP over the
    opening's `half` width. (0, 0) where the way is clear or `depth` is None. Pure."""
    if depth is None:
        return 0.0, 0.0
    seat, at = (float(seat[0]), float(seat[1])) if isinstance(seat, (list, tuple)) else (float(seat), 0.0)
    bar = (np.abs(along - at) < half) & (out < min(seat, 0.0)) & (out > -depth) & (over > LIP + TOLERANCE)
    return (float(-out[bar].min()), float(over[bar].max())) if bar.any() else (0.0, 0.0)


def pocket_fault(out, along, over, seat, step=None, water=False, crawl=False, roof=None, deck=None, half=None):
    """Why the pocket at seat `seat` (units past the side, or [out, along]: the front of the pocket, slid along the side by `along`) does not
    hold on points (`out`, `along` in units from the side and its middle, `over` the land minus the door's floor), None where it does: the
    threshold clear (LIP) over the opening's width, every point in the pocket (often none: it ends at the plate) at the floor (+-LIP), and the walls (regions())
    BAND_HEIGHT over the floor, INSET_HEIGHT where a neighbour's `step` is the back wall (E20). `water`: a water room's mouth, whose
    threshold is the water: a point under the floor reads as the water's surface (as lay_bank()'s; E20). `crawl`: a crawl opening's
    walls CRAWL_TOP (top_of()). `roof`: bool, the points whose land meets a bridge's deck (roofed()): solid to the deck, a wall however
    high the deck. `deck`: bool, the points of the threshold on the mouth's own deck (own_deck(): a bridge room's mouth at its deck's end,
    112509 S): the threshold walks on the deck there, at its floor, whatever the land under it. `half`: the frame's half width
    (mouth_frames.half_of()): the land before the frame clear (LIP) over it too, no flank rising before its edges (2783 W). The bake's
    own check (lay()) and --verify's (mouth_faults()). Pure."""
    if water:
        over = np.maximum(over, 0.0)
    if deck is not None:
        over = np.where(deck, 0.0, over)
    if roof is not None:
        over = np.where(roof, np.inf, over)
    thr, inside, back, flank = regions(out, along, seat)
    if thr.any() and float(over[thr].max()) > LIP + TOLERANCE:
        return "the threshold stands %.1f over the floor, %.1f at most" % (float(over[thr].max()), LIP)
    if half:
        before = flank_front(out, along, seat, half)
        if before.any() and float(over[before].max()) > LIP + TOLERANCE:
            return "the land before the frame stands %.1f over the floor, %.1f at most" % (float(over[before].max()), LIP)
    if thr.any() and float(over[thr].min()) < -OPEN_LOW:
        return DIPS + " %.1f under the floor, %.1f at most" % (-float(over[thr].min()), OPEN_LOW)
    if inside.any() and float(np.abs(over[inside]).max()) > LIP + TOLERANCE:
        return "the pocket's floor stands %.1f off the floor" % float(np.abs(over[inside]).max())
    top, least = top_of(crawl)
    need = least if step else top
    for name, walls in (("back", back), ("flank", flank)):
        if walls.any() and float(over[walls].min()) < need - TOLERANCE:
            return "the pocket's %s wall stands %.1f over the floor, %.1f needed" % (name, float(over[walls].min()), need)
        if not walls.any():
            return "no point in the pocket's %s wall" % name
    return None


def blocked(out, along, seat, over, parts, water=False, least=INSET_HEIGHT):
    """What holds the land the pocket at `seat` needs (E20): ([names of `parts` in the way], step). `parts`: {name: mask} of the land that is
    another's (UNLAID's names: the water and its strip, the other walks, the other rooms' stand areas, the earlier mouths' ground); `over`:
    the land minus the door's floor. A stand area in the first points behind the pocket's back that stands INSET_HEIGHT or more over the
    floor is no clash: that step is the back wall as it stands (`step`, its least height over the floor). At a `water` room the water in
    the threshold and the pocket is the floor, never in a wall. `least`: the step's least height (top_of(): CRAWL_TOP for a crawl). Pure."""
    thr, inside, back, flank = regions(out, along, seat)
    ground = thr | inside
    walls = back | flank
    names, step = [], None
    for name, mask in parts.items():
        if mask is None:
            continue
        if name == "water" and water:
            hit = mask & walls
        elif name == "stand":
            high = mask & back & (over >= least + TOLERANCE)
            hit = mask & (ground | flank | (back & ~high))
            if high.any() and not hit.any():
                step = round(float(over[high].min()), 2)
        else:
            hit = mask & (ground | walls)
        if hit.any():
            names.append(name)
    return names, (None if names else step)


def water_under_floor(out, along, seat, level, floor):
    """Whether the water before a dry room's side lies under its floor by more than OPEN_LOW: `level` is the stored level of the water's
    reach at each point (NaN where the bake wrote no water, water_levels()), and the highest over the seat's regions is the water a door
    there meets. A steep bank at the floor beside water that fills a valley below does not hold it up (8466 N, FIX.1093). Pure."""
    thr, inside, back, flank = regions(out, along, seat)
    met = (thr | inside | back | flank) & np.isfinite(level)
    return bool(met.any()) and float(level[met].max()) < float(floor) - OPEN_LOW


def rock_foot(out, along, over, foot, top):
    """Units past the side where rock already stands to the opening's `top` over the floor across the pocket's width (`over`: the land
    before the mouth minus the door's floor), its foot first within FOOT_MID behind the face's `foot`; `foot` where none does. The pocket
    (its front that foot) is cut into that rock, never a body raised a strip before it (E21 rule 3: 7645 N's block before its cliff). Pure."""
    across = np.abs(along) < POCKET_HALF
    for o in np.arange(float(foot), float(foot) + FOOT_MID + 1e-6, SLIDE_STEP):
        band = across & (out >= o) & (out < o + CELL / 8.0)
        if band.any() and float(over[band].min()) >= top - TOLERANCE:
            return round(float(o), 3)
    return foot


def dist_points(mask, most):
    """Points from a mask (4-neighbour rings), up to `most`."""
    d = np.full(mask.shape, float(most))
    grown = mask.copy()
    d[grown] = 0.0
    for k in range(1, most):
        p = np.pad(grown, 1)
        grown = grown | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
        d = np.where(grown & (d >= most), float(k), d)
    return d


def window_of(plate, letter, box, inside=0.1, foot=(0.0, 0.0)):
    """(j0, j1, i0, i1): the fine points over the cell beyond the side, PAD units either side along it and 28 units out, `inside` cells
    into the room; wider either side or farther out where `foot` (units from the side's middle along it, units out) asks more."""
    cx, cy = middle(plate)
    pw, ph = (plate.get("part") or [CELL, CELL])[:2]
    reach, wide = max(28.0, foot[1]) / CELL, max(PAD + (pw if letter in "ns" else ph) / 2.0, foot[0]) / CELL
    if letter == "n":
        x0, x1, y0, y1 = cx - wide, cx + wide, cy + ph / 2.0 / CELL - inside, cy + ph / 2.0 / CELL + reach
    elif letter == "s":
        x0, x1, y0, y1 = cx - wide, cx + wide, cy - ph / 2.0 / CELL - reach, cy - ph / 2.0 / CELL + inside
    elif letter == "e":
        x0, x1, y0, y1 = cx + pw / 2.0 / CELL - inside, cx + pw / 2.0 / CELL + reach, cy - wide, cy + wide
    else:
        x0, x1, y0, y1 = cx - pw / 2.0 / CELL - reach, cx - pw / 2.0 / CELL + inside, cy - wide, cy + wide
    i0 = int(math.floor((x0 - box["west"] + 0.5) * FINE))
    i1 = int(math.ceil((x1 - box["west"] + 0.5) * FINE))
    j0 = int(math.floor((box["north"] + 0.5 - y1) * FINE))
    j1 = int(math.ceil((box["north"] + 0.5 - y0) * FINE))
    return j0, j1, i0, i1


def cones(shape, stands, zone=None, floor=None):
    """(stand_any, least, most) over a window: the stand areas `stands` ([(mask, floor)] or [(mask, floor, own)], `own` the mouth's own
    room's) together, and the fields the land is never cut under (CONE a unit under another room's floor, out to CONE_REACH points) nor
    raised or filled over (its cone); -inf / inf where none holds. `zone`: the sides' band (band_zone(), a weight 0..1) where the
    neighbours' cones do not apply (E14): there `least` is the cave's `floor` and `most` BAND_HEIGHT over it (eased by the weight), the
    own room's cone only ever widened to them; outside it all as before."""
    stand_any = np.zeros(shape, bool)
    least = np.full(shape, -np.inf)
    most = np.full(shape, np.inf)
    for stand in stands:
        mask, level = stand[0], stand[1]
        own = len(stand) > 2 and bool(stand[2])
        stand_any |= mask
        d = dist_points(mask, CONE_REACH + 1) * UNIT
        near = d < CONE_REACH * UNIT
        lo = np.where(near, level - CONE * d, -np.inf)
        hi = np.where(near, level + CONE * d, np.inf)
        if zone is not None and floor is not None:
            w = zone
            band_lo = np.broadcast_to(np.asarray(floor, np.float64), shape)
            band_hi = band_lo + BAND_HEIGHT
            with np.errstate(invalid="ignore"):
                lo_b = np.where(np.isfinite(lo), lo + (np.minimum(lo, band_lo) - lo if own else band_lo - lo) * w, lo)
                hi_b = np.where(np.isfinite(hi), hi + (np.maximum(hi, band_hi) - hi if own else band_hi - hi) * w, hi)
            lo, hi = np.where(w > 0.0, lo_b, lo), np.where(w > 0.0, hi_b, hi)
        least = np.maximum(least, lo)
        most = np.minimum(most, hi)
    return stand_any, least, most


def band_zone(out, along, run):
    """The sides' band past a side (E14), a weight 0..1 over points `out`, `along` (units from the side and its middle; `run` the side's
    length): 1 from BAND_IN inside the side line (where a pocket slid back into the own cell has its threshold, E20) to BAND_DEPTH past
    it along the side, easing out over BAND_END past its ends; 0 elsewhere."""
    s = np.abs(along) - run / 2.0
    return np.where((out >= -BAND_IN) & (out <= BAND_DEPTH), 1.0 - smoothstep(0.0, BAND_END, s), 0.0)


def taken_beyond(m, plate, plates, index=None):
    """Whether the cell beyond the side of mouth `m` holds another room (a plate whose middle lies in it): the band depth mode (E12). A
    bridge's plate is no room on the land there (its deck stands over it): the cell stays free."""
    return beyond_of(m, plate, plates, index) is not None


def across_of(m):
    """The room across the mouth's own way (its edge key "a:dir|b:dir", the other end from `m["room"]`), "" for none."""
    return _across(str(m.get("key", "")), str(m["room"]))


def _across(key, room):
    """across_of() by its two strings: two splits, cheaper than any memo's lookup and record (building_fronts.lay_all() asks it once a
    corridor a mouth)."""
    ends = [t.split(":")[0] for t in key.split("|")]
    rest = [e for e in ends if e and e != room]
    return rest[0] if rest else ""


def drops_of(edges):
    drops, others = set(), set()
    for e in edges:
        if not (e.get("exit_a") or e.get("exit_b")):
            continue
        a, b = str(e.get("a", "")), str(e.get("far") or e.get("b", ""))
        if e.get("one_way_kind") == "drop-or-ledge":
            drops.add((a, b) if e.get("exit_a") else (b, a))
        else:
            others.add(frozenset((a, b)))
    return frozenset(drop for drop in drops if frozenset(drop) not in others)


def falls_onto(drops, plates, room, floor):
    return [{above, room} for above, below in sorted(drops)
            if below == room and plates.get(above, {}).get("f", floor) - floor >= RISE]


def beyond_index(plates):
    """The plates beyond_of() reads, by the cell their rectangle's middle lies in: {(floor(x), floor(y)): [(order in `plates`, room, x, y)]}."""
    index = {}
    for order, (rid, other) in enumerate(plates.items()):
        if "c" not in other or other.get("kind") == "bridge":
            continue
        ox, oy = middle(other)
        index.setdefault((math.floor(ox), math.floor(oy)), []).append((order, str(rid), ox, oy))
    return index


def beyond_of(m, plate, plates, index=None):
    """The room whose rectangle's middle lies in the cell beyond the side of mouth `m` (taken_beyond()), None for none. By the rooms'
    rectangles (middle()), never the plates' points `c`: the planes stage moves a clipped plate's `c` up to 5/16 cell off its rectangle,
    and two rooms clipped at their shared side move apart (120965 at -125.3125, 120962 north of it at -123.6875: 0.625 cell from the
    cell sought, so the cell read free, the mouth took its full body and "a walk across" refused it: no pocket, FIX.531). The first such
    plate in the order of `plates`; `index`: beyond_index() of `plates`, made once by a caller that asks for many mouths."""
    cx, cy = middle(plate)
    pw, ph = (plate.get("part") or [CELL, CELL])[:2]
    sx, sy = {"e": (1, 0), "w": (-1, 0), "n": (0, 1), "s": (0, -1)}[m["side"]]
    half = (pw if m["side"] in "ew" else ph) / 2.0
    bx, by = cx + sx * (half + CELL / 2.0) / CELL, cy + sy * (half + CELL / 2.0) / CELL
    index = beyond_index(plates) if index is None else index
    found = [(order, rid) for gx in {math.floor(bx - 0.5), math.floor(bx + 0.5)} for gy in {math.floor(by - 0.5), math.floor(by + 0.5)}
             for order, rid, ox, oy in index.get((gx, gy), ()) if rid != str(m["room"]) and abs(ox - bx) < 0.5 and abs(oy - by) < 0.5]
    return min(found)[1] if found else None


def tilted(plate, letter):
    """Whether the room's plate tilts its side's middle more than LIP off its floor, under or over (E15, E20): the mouth's terrace and pocket are cut to the
    door's floor (door_floor(), the room's own level the game stands the piece at), never to the plate's lower edge (a pit before the door: 8762 E);
    there the terrace is a fill at the door's floor, its apron easing down to the plate. Counted (`mouth_tilted`), laid as any."""
    cx, cy = middle(plate)
    pw, ph = (plate.get("part") or [CELL, CELL])[:2]
    sx, sy = {"e": (1, 0), "w": (-1, 0), "n": (0, 1), "s": (0, -1)}[letter]
    mx, my = cx + sx * pw / 2.0 / CELL, cy + sy * ph / 2.0 / CELL
    return abs(float(floor_at(plate, letter, np.array(mx), np.array(my))) - door_floor(plate)) > LIP


def merge_cuts(sub, bits):
    for bit, shift in land_codecs.CUT_EDGES:
        mask = (bits & bit) != 0
        sub[mask] &= ~np.uint8(bit | (land_codecs.Q_MASK << shift))
    sub |= bits


def band_back(bits, new, held, path, out, along, seat):
    height, width = new.shape
    for da, db, bit, shift in ((0, 1, 1, 2), (1, 0, 2, 5)):
        a, b = np.s_[:height - da, :width - db], np.s_[da:, db:]
        forward = out[b] > out[a]
        inside = np.minimum(out[a], out[b])
        across = np.abs(along[a] - seat[1])
        edge = (inside >= seat[0] + POCKET_DEPTH) & (inside < BAND_DEPTH) & (np.maximum(out[a], out[b]) >= BAND_DEPTH)
        edge &= np.where(forward, ~held[a] & path[b], path[a] & ~held[b])
        drop = np.where(forward, new[a] - new[b], new[b] - new[a])
        steep = edge & (across < POCKET_HALF) & (drop >= CUT_LEAST)
        if not steep.any():
            continue
        paired = edge.copy()
        if db:
            paired[1:] &= edge[:-1]
            paired[:-1] &= edge[1:]
        else:
            paired[:, 1:] &= edge[:, :-1]
            paired[:, :-1] &= edge[:, 1:]
        steep &= paired
        close = steep.copy()
        if db:
            close[1:] |= steep[:-1]
            close[:-1] |= steep[1:]
        else:
            close[:, 1:] |= steep[:, :-1]
            close[:, :-1] |= steep[:, 1:]
        add = edge & close & ((bits[a] & bit) == 0)
        q = np.where(forward, land_codecs.Q_STEPS // 2, land_codecs.Q_STEPS // 2 - 1)
        bits[a][add] |= (bit | (q[add] << shift)).astype(np.uint8)


def cut_bits(fields, new, keep):
    """The cut bits (as word_cliffs, cuts.bin: east bit 0, south bit 1, the crossing in bits 2-4 / 5-7) where one of `fields` (positive
    inside) changes sign between two points whose land differs by CUT_LEAST or more, not on `keep`; the first field wins an edge. (bits,
    edges)."""
    H, W = new.shape
    bits = np.zeros((H, W), np.uint8)
    edges = 0
    for k, field in enumerate(fields):
        if field is None:
            continue
        for (da, db, bit, shift) in ((0, 1, 1, 2), (1, 0, 2, 5)):
            pp, pq, ka, kb = field[:H - da, :W - db], field[da:, db:], keep[:H - da, :W - db], keep[da:, db:]
            cross = ((pp > 0.0) != (pq > 0.0)) & ~((ka & kb) if k == 0 else (ka | kb))
            cross &= np.abs(new[:H - da, :W - db] - new[da:, db:]) >= CUT_LEAST
            for j, i in zip(*np.nonzero(cross)):
                if bits[j, i] & bit:
                    continue
                fr = float(pp[j, i] / (pp[j, i] - pq[j, i]))
                q = int(np.clip(math.floor(float(np.clip(fr, 0.0, 0.999)) * land_codecs.Q_STEPS), 0, land_codecs.Q_STEPS - 1))
                bits[j, i] |= bit | (q << shift)
                edges += 1
    return bits, edges


def lay(m, *args, **kw):
    """lay_once() levelled for the frame the mouth will really stand (mouth_frames.laid_for_frame(); its `framed`: default planned_half()),
    its body snug (body_lift()); where that finds no seat (E12, E21, the pocket), the body as before (the row's `body` "wide"). An ordinary
    bare first (bake/planes/mouth_sunk.py; its row's `bare`), else as before (`unbare`: why)."""
    bare = mouth_sunk.first(lay_once, m, *args, **kw)
    if bare is not None and "seat" in bare[2]:
        return bare
    got = mouth_frames.laid_for_frame(lay_once, m, *args, **dict(kw, snug=True))
    wide = got if "seat" in got[2] else mouth_frames.laid_for_frame(lay_once, m, *args, **kw)
    got = (wide[:2] + (dict(wide[2], body="wide"),) + wide[3:]) if "seat" in wide[2] and wide is not got else got
    return got if bare is None else got[:2] + (dict(got[2], unbare=bare[2].get("unlaid") or bare[2].get("unseated", "")),) + got[3:]


def lay_once(m, plate, h, win, box, keep, stands, walks=None, band=False, parts=None, roof=None, canyon=None, foreign=None, framed=None,
             fitted=None, snug=False, bare=False, level=None):
    """One mouth `m` ({key, room, side, value}) on its window of the land `h` (float32, window `win` of the fine grid): (new land, cut bits
    (as word_cliffs: east bit 0, south bit 1, the crossing in bits 2-4 / 5-7: the rock's faces and every value's pocket), a report row,
    the terrace's footprint and face (a mask; None for none)). Raises the stamp behind the side, then cuts and fills the terrace before its
    face (terrace(): from the room's edge to the face's foot) and the pocket at its back (pocket(): the seat is its front, E13). The floor
    is the door's (the plate's `f`, E15; a plate tilted more than LIP under it at the side is counted: tilted()). Inside the sides'
    band the neighbours' cones do not apply (cones(), E14). `keep`: bool mask of what stays as it is (water and its strip, walks, terraces
    laid before, the own way's walk: the stamp's); `walks`: the other walks (default all of `keep`: a mouth whose body they take more than
    WALK_SHARE of is `unlaid`, UNLAID["walk"]); `stands`: [(mask, floor[, own])] of every room's stand area. `band`: the cell beyond is
    another room's (taken_beyond()): the lip on the side line (shape()'s band mode), raised only where the land does not already stand
    RISE over the floor. `parts`: {name: mask} of the land that is another's, by UNLAID's names (lay_all(): the water, the other walks,
    the earlier mouths' ground; the other rooms' stand areas are added here; default: all of `keep` a walk). E20: the own room's stand
    area and the own way's walk never hold the pocket; the pocket tries seats_to_try() and seats at the first whose land is nobody else's
    (blocked()) and whose pocket holds; none free: `unlaid` with the reason at the side's middle (UNLAID), nothing laid. A water room's
    (its plate's `water`) threshold is the water (pocket_fault(water)). `m["crawl"]`: a crawl opening (CRAWL_KINDS): its band lip, pocket
    walls and face CRAWL_TOP high (top_of()). `roof`: the window's deck_roof() (None: no bridge): the land laid no higher under a deck
    (under_roof()). `foreign`: bool, the other rooms' stand areas and the walks (lay_all()): a seat that moves one is never laid (E12)."""
    j0, j1, i0, i1 = win
    letter, value = m["side"], m["value"]
    crawl = bool(m.get("crawl"))
    top, step_least = top_of(crawl)
    row = {"key": m["key"], "room": m["room"], "side": letter, "value": value}
    if band:
        row["band"] = True
    if crawl:
        row["crawl"] = True
    jj, ii = np.mgrid[j0:j1, i0:i1]
    ex, ny = east_cells(box, ii), north_cells(box, jj)
    out, along, run = frame(plate, letter, ex, ny)
    run = run * 2.0
    hd = h.astype(np.float64)
    base = np.full(hd.shape, door_floor(plate))
    scale, cap = mouth_relief.capped_for(fitted, value, band)
    lift, phi = shape(value, m["key"], out, along, run, top / BAND_HEIGHT if band else scale, ex=ex, ny=ny, letter=letter, band=band)
    lift = lift if cap is None else np.minimum(lift, cap)
    stand_any, least, most = cones(h.shape, stands, band_zone(out, along, run), base)
    target = np.minimum(np.maximum(hd, base + lift), np.maximum(most, hd))
    target = np.where(out < -0.1 * CELL, hd, target)
    if band:
        target = np.where(hd - base >= min(RISE, top), hd, target)
    body = (lift > 1.0) & (np.abs(along) <= run / 2.0)
    walked = keep if walks is None else walks
    shore = plate.get("water") is not None and not m.get("shut")
    if body.any() and float(walked[body].mean()) > WALK_SHARE and not band:
        row["walk_share"] = round(float(walked[body].mean()), 2)
        if not shore:
            row["unlaid"] = UNLAID[m.get("shut") or "walk"]
            return None, None, row, None
        target, phi, row["unstamped"] = hd, np.full(hd.shape, -1.0), True
    if bare and mouth_sunk.wet_near(plate, (parts or {}).get("water"), out, along, run):
        return None, None, dict(row, unlaid=mouth_sunk.WET), None
    hill = bool(m.get("hill"))
    target, phi = (hd, np.full(hd.shape, -1.0)) if bare or hill else (target, phi)
    depth = BAND_DEPTH if band else HELD if value == "rock_face" else CENTRE.get(value, 9.0) + 8.0
    wgt = smoothstep(0.0, float(EASE), dist_points(keep, EASE + 1))
    wgt = np.where(stand_any, 0.0, wgt)
    wgt = wgt * (1.0 - smoothstep(depth + BACK_REACH - 6.0, depth + BACK_REACH, out))
    new = np.maximum(hd, hd * (1.0 - wgt) + target * wgt)
    if tilted(plate, letter):
        row["tilted"] = True
    foot = foot_of(value, m["key"], plate, letter, run, band)
    if foot is None:
        row["unseated"] = "no face's foot past the side"
        return _laid(row, new, hd, (phi,) if value in ROCK else (), keep, None, band, lift, along, run)
    foot = 0.0 if band else foot
    water = plate.get("water") is not None
    others = [s for s in stands if not (len(s) > 2 and s[2])]
    other_any, least, most = cones(h.shape, others, band_zone(out, along, run), base)
    parts = dict({"walk": keep} if parts is None else parts, stand=other_any)
    held = other_any.copy()
    for mask in parts.values():
        if mask is not None:
            held |= mask
    if not water:
        held |= floor_points(plate, box, win)
    drain = parts.get("water") if parts.get("water") is not None else np.zeros(hd.shape, bool)
    for s_ in stands:
        drain = drain | s_[0]
    sx, sy = {"e": (1, 0), "w": (-1, 0), "n": (0, 1), "s": (0, -1)}[letter]
    half = (plate.get("part") or [CELL, CELL])[0 if letter in "ew" else 1] / 2.0
    cx, cy = middle(plate)
    width = 2.0 * min(MOUTH_HALF, run * 0.45)
    framed = mouth_frames.planned_half(m, band) if framed is None else framed
    narrowest = max(TERRACE_LEAST, framed + TERRACE_MARGIN)
    if hill:
        width = min(width, 2.0 * narrowest)
        top = max(top, float(fitted["top"]) + mouth_frames.UNDER_LAND) if fitted and fitted.get("top") is not None else top
    if value in ROCK and not band:
        foot = rock_foot(out, along, hd - base, foot, top)
    up_most, down_most = rim_most(value, band, crawl)
    lip = (lift > FOOTPRINT_LIFT) & (np.abs(along) <= run / 2.0 + BAND_END) if band else np.zeros(hd.shape, bool)
    crag = BAND_CRAG if band else CRAG.get(value, BAND_CRAG)
    crag = crag if cap is None else max(0.0, min(crag, cap - top))
    first = chosen = None
    at_middle = None
    tore = dip = None
    lasts = hand_seats(m["hand"]) if m.get("hand") else []
    seats = seats_to_try(foot, run, water, m.get("along"))
    if shore:
        seats += mouth_water.bank_seats(out, along, hd - base, run, seats, regions, POCKET_HALF, WATER_REACH,
                                        None if roof is None else np.isfinite(roof))
    moved = near = None
    cleared = False
    for seat, whole in [(s, w) for s in seats + lasts for w in (True, False)]:
        last = any(seat is h for h in lasts)
        if last and (not tore or near is not None):
            continue
        names, step = blocked(out, along, seat, new - base, parts, water, step_least)
        if at_middle is None:
            at_middle = names
        if names:
            continue
        o, at = seat
        seat_xy = (cx + (sx * (half + o) + (at if letter in "ns" else 0.0)) / CELL,
                   cy + (sy * (half + o) + (at if letter in "ew" else 0.0)) / CELL)
        bar, _height = bar_before(out, along, new - base, seat, m.get("stand_in"), max(POCKET_HALF, framed))
        if not whole and (cleared or bar == 0.0):
            continue
        reach = max(max(o, 0.0) + MOUTH_IN, o + bar if whole else 0.0)
        t_new, psi = terrace(new, ex, ny, seat_xy, (-sx, -sy), base, width, reach, m["key"], held, least, most,
                             mouth_sunk.TOP + TOLERANCE if bare else FACE_LEAST, narrowest=narrowest)
        p_new, wall, area = pocket(t_new, ex, ny, seat_xy, (-sx, -sy), base, reach, held, least, most, mouth_sunk.TOP if bare else
                                   top if step is None else min(top, step), m["key"], mouth_sunk.CRAG if bare else crag, value == "hump", framed,
                                   (framed, BODY_DEPTH + (mouth_frames.fill_of(out, along, seat) or POCKET_DEPTH) - POCKET_DEPTH) if snug and not bare else None, bare,
                                   hill)
        wall = mouth_sunk.cuts(out, along, seat, wall) if bare else wall
        p_new = under_roof(p_new, roof, ~held)
        p_new = p_new if cap is None else np.minimum(p_new, np.maximum(hd, base + cap))
        p_new = off_line(p_new, hd, out, along, seat, ~held, POCKET_HALF + POCKET_RIM)
        ground = np.logical_or(*regions(out, along, seat)[:2])
        area = area | ((mouth_sunk.walls_of(out, along, seat) if bare else np.zeros(hd.shape, bool)) & ~held)
        p_new, filled, left = close_hollows(hd, p_new, ~held, drain | ground)
        area = area | filled
        if left > HOLLOW_LEFT:
            tore = tore or (round(left, 1), 0.0)
            continue
        mine = ((psi > -FACE_DEPTH) | area | lip) & ~held
        if foreign is not None and bool((np.asarray(foreign, bool) & (np.abs(p_new - hd) > 0.05)).any()):
            moved = True
            continue
        up, down = mouth_rim(p_new, mine, stood_of(mine, p_new, hd, base), **canyon_rim(canyon, door_floor(plate)))
        edge = np.zeros(mine.shape, bool)
        edge[[0, -1], :] = True
        edge[:, [0, -1]] = True
        if (mine & edge).any():
            up = max(up, float(np.abs(p_new - hd)[mine & edge].max()))
        if up > up_most or down > down_most:
            tore = tore or (round(up, 1), round(down, 1))
            continue
        kept = stored(p_new).astype(np.float64)
        fault = mouth_sunk.fault(out, along, kept - base, seat, hd - base) if bare else \
            pocket_fault(out, along, kept - base, seat, step, water, crawl, None if roof is None else roofed(kept, roof, base),
                         own_deck(plate, roof, door_floor(plate)), framed)
        tried = (seat, step, p_new, psi, wall, area, fault, rim_margin(up, down, up_most, down_most))
        if fault is not None and fault.startswith(DIPS):
            dip = dip or fault
            continue
        if fault is None:
            cleared = whole
            rank = grade(tried[-1], out, along, kept - base, seat, fitted if value in ROCK else None)
            if rank >= SET_IN:
                chosen = tried
                break
            near = near if near is not None and near[0] >= rank else (rank, tried)
            continue
        if first is None:
            first = tried
    chosen = chosen or (near[1] if near else None)
    if chosen is None and first is None:
        dip = dip or (not water and "water" in (at_middle or []) and bool(seats) and level is not None
                      and water_under_floor(out, along, seats[0], level, door_floor(plate)))
        row["unlaid"] = UNLAID[m["shut"]] if m.get("shut") else UNLAID["tear"] if tore else UNLAID["dip"] if dip else \
            UNLAID["moves"] if moved else next(UNLAID[k] for k in UNLAID if k in at_middle)
        if tore:
            row["rim"] = list(tore)
        return None, None, row, None
    seat, step, new_p, psi, wall, area, fault, margin = chosen or first
    row["rim_margin"] = round(float(margin), 3)
    _bar, height = bar_before(out, along, new_p - base, seat, m.get("stand_in"))
    if height > 0.0:
        row["barred"] = round(height, 2)
    thr = regions(out, along, seat)[0] & ~held
    if thr.any() and float((hd - base)[thr].max()) > LIP + TOLERANCE:
        row["tilted"] = True
    if any(seat is h for h in lasts):
        row["hand"] = True
    if fault is None:
        row["seat"] = [round(float(seat[0]), 2), round(float(seat[1]), 2)] + ([step] if step is not None else [])
        row["face_top"] = mouth_frames.face_top(out, along, seat, new_p - base)
        row.update(framed=round(float(framed), 3), run=round(float(run), 2))
        row["fill"] = mouth_frames.fill_of(out, along, seat)
        row.update({"frame_first": fitted["model"]} if fitted and fitted["model"] else {"bare": True} if bare else {})
    else:
        row["unseated"] = fault
    footprint = ((psi > -FACE_DEPTH) | area) & ~held
    result = _laid(row, new_p, hd, (wall,) + ((psi, phi) if value in ROCK else ()), held, footprint, band, lift, along, run)
    if band and value in ROCK and fault is None:
        bits = result[1]
        path = walked & ~other_any & ~floor_points(plate, box, win)
        for key in ("water", "mouth"):
            if parts.get(key) is not None:
                path &= ~parts[key]
        band_back(bits, new_p, held, path, out, along, seat)
        row["cut_edges"] = int(np.count_nonzero(bits & 1) + np.count_nonzero(bits & 2))
    return result


def _laid(row, new, hd, fields, keep, footprint, band, lift, along, run):
    """lay()'s return for a laid mouth: (land, cut bits, row with its counts, footprint: the terrace and pocket and a band lip)."""
    bits, edges = cut_bits(fields, new, keep)
    moved = new - hd
    row.update({"cut_edges": edges, "raised_points": int((moved > 0.05).sum()), "raised_most": round(float(moved.max()), 2),
                "lowered_points": int((moved < -0.05).sum()), "lowered_most": round(float(-moved.min()), 2)})
    if band:
        lip = (lift > FOOTPRINT_LIFT) & (np.abs(along) <= run / 2.0 + BAND_END) & ~keep
        footprint = lip if footprint is None else footprint | lip
    return new.astype(np.float32), bits, row, footprint


FACE_REACH = 2.0 * FACE_DEPTH
UP_LOW = "the bank is no face over its sill: the rock at the water"
UP_LOOSE = "its pocket does not hold in the bank: the rock at the water"


def bank_face(out, along, over, back):
    """Whether a face stands behind a bank pocket whose front is `back` units past the side (`over`: the land minus the mouth's floor): across
    the opening's width, within FACE_REACH behind the pocket's back, the land stands INSET_HEIGHT or more over the floor (its upper quarter:
    the cliff's top, the opening and its lintel cut into it), never a body raised alone on a low bank (FIX.645: 12721's cliff yes, 4745's
    grassy bank no). Pure."""
    behind = (np.abs(along) < POCKET_HALF) & (out >= back + POCKET_DEPTH) & (out < back + POCKET_DEPTH + FACE_REACH)
    return bool(behind.any()) and float(np.percentile(over[behind], 75)) >= INSET_HEIGHT - TOLERANCE


def lay_bank(m, plate, h, win, box, keep, stands, wet, roof=None, canyon=None):
    """One `bank` mouth (an opening in a water room's shore, where the shore rises in front of it: 11152 S, 71268 W) on its window of the land
    `h`: (new land, cut bits (the pocket's), a report row, the terrace's footprint and face). No stamp: a terrace (terrace()) cut into the
    shore at the room's floor, which is the water's level, its back BANK_BACK past where the water ends across the side's middle (shore_of(),
    may be inside the room), and the pocket at its back (pocket()), its front the seat, as for a raising mouth. A pocket that does not hold there (a
    bank lower than the opening) lays nothing (UNLAID "loose"): no bare body is left on the bank. `keep`: water, walks and
    terraces laid before (never touched); `stands`: the other rooms' stand areas; `wet`: the water mask."""
    j0, j1, i0, i1 = win
    letter = m["side"]
    row = {"key": m["key"], "room": m["room"], "side": letter, "value": m["value"]}
    jj, ii = np.mgrid[j0:j1, i0:i1]
    ex, ny = east_cells(box, ii), north_cells(box, jj)
    out, along, run = frame(plate, letter, ex, ny)
    hd = h.astype(np.float64)
    floor = mouth_floor(m, plate)
    base = np.full(hd.shape, floor)
    shore = shore_of(out, along, wet)
    if shore is None:
        row["skipped"] = "no water before the bank mouth across its side's middle"
        return None, None, row, None
    if tilted(plate, letter):
        row["tilted"] = True
    stand_any, least, most = cones(h.shape, stands, band_zone(out, along, run * 2.0), base)
    sx, sy = {"e": (1, 0), "w": (-1, 0), "n": (0, 1), "s": (0, -1)}[letter]
    half = (plate.get("part") or [CELL, CELL])[0 if letter in "ew" else 1] / 2.0
    cx, cy = middle(plate)
    back = shore + BANK_BACK
    if m.get("up") and not bank_face(out, along, hd - floor, back):
        row["skipped"] = UP_LOW
        return None, None, row, None
    seat_xy = (cx + sx * (half + back) / CELL, cy + sy * (half + back) / CELL)
    held = keep | stand_any
    framed = mouth_frames.planned_half(dict(m, crawl=False))
    new, psi = terrace(hd, ex, ny, seat_xy, (-sx, -sy), base, 2.0 * min(MOUTH_HALF, run * 0.9), BANK_BACK + MOUTH_IN, m["key"],
                       held, least, most, narrowest=max(TERRACE_LEAST, framed + TERRACE_MARGIN))
    new, wall, area = pocket(new, ex, ny, seat_xy, (-sx, -sy), base, BANK_BACK + MOUTH_IN, held, least, most, key=m["key"], crag=BAND_CRAG,
                             earth=True, half=framed)
    new = under_roof(new, roof, ~held)
    row["shore"] = round(shore, 2)
    mine = ((psi > -FACE_DEPTH) | area) & ~held
    up, down = mouth_rim(new, mine, stood_of(mine, new, hd, base), floor, **canyon_rim(canyon, floor))
    up_most, down_most = rim_most(m["value"])
    if up > up_most or down > down_most:
        row["unlaid"] = UNLAID["tear"]
        row["rim"] = [round(up, 1), round(down, 1)]
        return None, None, row, None
    if pocket_fault(out, along, np.where(wet, 0.0, new - base), back, roof=None if roof is None else roofed(new, roof, base),
                    half=framed) is not None:
        row["unlaid"] = UNLAID["loose"]
        return None, None, row, None
    row["seat"] = [round(float(back), 2), 0.0]
    row["face_top"] = mouth_frames.face_top(out, along, back, np.where(wet, 0.0, new - base))
    row["framed"] = round(float(framed), 3)
    row["fill"] = mouth_frames.fill_of(out, along, back)
    bits, edges = cut_bits((wall,), new, keep)
    moved = new - hd
    row.update({"cut_edges": edges, "raised_points": int((moved > 0.05).sum()), "raised_most": round(float(moved.max()), 2),
                "lowered_points": int((moved < -0.05).sum()), "lowered_most": round(float(-moved.min()), 2)})
    return new.astype(np.float32), bits, row, ((psi > -FACE_DEPTH) | area) & ~held


def lay_all(mouths, plates, fine, box, wet, cores, corridors, cuts=None, rock=None, roof=None, ways=None, mouth_doors=None, canyon=None, pieces=None,
            level=None, drops=frozenset(), holds=None):
    """Every mouth on the land `fine` (the whole fine grid, in place), and its cuts and rock paint when given: (rows, laid). A terrace once
    laid is kept from the mouths after it (two rooms a cell apart, each with a mouth into it: the second's rock never fills the first's
    notch). `wet`: the water mask; `cores`: [(room, (c0, c1, d0, d1))] the stand areas; `corridors`: corridors.bin's rows. A mouth whose cell
    beyond holds another room (taken_beyond()) is laid in the band depth mode (E12), a bank one too. Each laid row carries `footprint` (runs_of():
    the terrace, its face and a band lip, which the side bake holds under `mouth`) and `moved_others`: the points of another room's stand
    area or of a walk the mouth moved (E12's ratchet: 0). `roof`: deck_roof() of the whole grid (None: worked out from `plates`). `ways`:
    bool over the grid, the other portals' doors' thresholds (held at their floors before the mouths, bake/edges/door_sites.py): kept as walks.
    `canyon`: int8 over the grid, the canyons' held parts (FEAT.227; canyon_rim()); a row's `canyon`: those beside its footprint ({part: runs}).
    `level`: float over the grid, the water's reach level where the bake wrote water, NaN elsewhere (walked_surface.water_levels()).
    `drops`: {(from, to)} of the one-way drops (drops_of()): one from a face's height over the mouth's floor into the mouth's room is a fall,
    no walk that holds the bank under it. A mouth `hidden` changes no grid: its row's `patch` holds what laying it would change
    (bake/planes/mouth_patch.py), its threshold of `holds` (hidden_thresholds()) under it; its footprint is kept from the later ones."""
    return _lay_all(mouths, plates, fine, box, wet, cores, corridors, cuts, rock, roof, ways, mouth_doors, canyon, pieces, level, drops, holds)


def corridor_boxes(corridors):
    """Each corridors.bin row's extent in cells (x_lo, x_hi, y_lo, y_hi), None for a row with no points: corridor_lines() skips a row off its
    window by the same test, so passing only the rows near a window lays the same points (FEAT.517 R2 A: every row was read a mouth)."""
    out = []
    for row in corridors:
        xs, ys = row[8][0::3], row[8][1::3]
        out.append((min(xs), max(xs), min(ys), max(ys)) if xs else None)
    return out


def near_rows(corridors, boxes, win, box):
    """The rows of `corridors` whose extent comes within two cells of the window (a superset of those corridor_lines() reads)."""
    j0, j1, i0, i1 = win
    x_lo, x_hi = east_cells(box, np.array([i0, i1 - 1])) + np.array([-2.0, 2.0])
    y_hi, y_lo = north_cells(box, np.array([j0, j1 - 1])) + np.array([2.0, -2.0])
    return [r for r, b in zip(corridors, boxes) if b is not None and not (b[1] < x_lo or b[0] > x_hi or b[3] < y_lo or b[2] > y_hi)]


def digest_of(m, plate, win, box, before, keep, stands, walks, band, parts, roof, part_, others, banked, shut, floor, wet, level, row):
    """The digest of all one mouth's laying reads (FEAT.517 R2 A, _lay_all()'s pieces): its record and plate, its window's land and masks,
    the stand areas about it, the frames' table (mouth_frames.table(), read by the frame's fit) and the switches of the laying."""
    from bake.shared.piece_digest import digest
    return digest(m, plate, win, box, before, keep, [(mask, float(med), bool(own)) for mask, med, own in stands], walks, bool(band),
                  {k: parts[k] for k in sorted(parts)}, roof, part_, others, bool(banked), shut, float(floor), wet, level, row,
                  _frames_bytes())


@code_ran.memo(1)
def _frames_bytes():
    if not os.path.exists(mouth_frames.TABLE):
        return b""
    with open(mouth_frames.TABLE, "rb") as handle:
        return handle.read()


class _Laying:
    """One pass of _lay_all(): its constants (read by every mouth, changed by none) and the two grids the mouths change one after another,
    the land and `held` (the rings of the terraces laid). compute() reads the grids only in region()'s boxes: a mouth's window and the stand
    areas that meet it (their medians); commit() writes them only in its window."""

    def __init__(self, plates, fine, box, wet, cores, corridors, cuts, rock, roof, ways, mouth_doors, canyon, pieces, level=None,
                 drops=frozenset(), holds=None):
        self.drops = drops
        self.holds = holds or {}
        self.plates, self.fine, self.box, self.wet, self.cores, self.corridors = plates, fine, box, wet, cores, corridors
        self.level = level
        self.cuts, self.rock, self.ways, self.mouth_doors, self.canyon, self.pieces = cuts, rock, ways, mouth_doors, canyon, pieces
        self.roof = deck_roof(plates, box, fine.shape) if roof is None else roof
        self.held = np.zeros(fine.shape, bool)
        self.core_of = {str(oid): c for oid, c in cores}
        self.boxes = corridor_boxes(corridors)
        self.index = beyond_index(plates)
        self.rows, self.laid = [], 0

    def plan(self, m):
        """(row, m, plate, shut, floor, band, banked, win): the mouth's record as laid and its window, or (row, ...None) for a mouth
        skipped before its window."""
        plate = self.plates.get(m["room"])
        row = {"key": m["key"], "room": m["room"], "side": m["side"], "value": m["value"]}
        none = (None,) * 7
        if plate is None or "c" not in plate or "f" not in plate:
            return (dict(row, **({"skipped": UP_LOW} if m.get("up") else {"unlaid": UNLAID["land"]})),) + none
        shut = mouth_water.excluded(m, plate, self.plates, middle)
        if shut in (mouth_water.UNDER, mouth_water.FALLS):
            return (dict(row, unlaid=UNLAID[shut]),) + none
        m = dict(m, stand_in=stand_depth(plate, m["side"], self.core_of.get(str(m["room"])), self.box), **({"shut": shut} if shut else {}))
        floor = mouth_floor(m, plate)
        if m.get("up") and shut:
            return (dict(row, skipped=UP_LOW),) + none
        band = taken_beyond(m, plate, self.plates, self.index) and not m.get("up")
        banked = m["value"] == BANK and not band
        inner = 0.0 if m["stand_in"] is None else (m["stand_in"] + 2.0 * APRON_LEN) / CELL
        win = window_of(plate, m["side"], self.box, BANK_IN / CELL if banked else max(WINDOW_IN, inner))
        hold = self.hold_of(m)
        if hold:
            d0, d1, c0, c1 = hold[0]
            win = (min(win[0], d0), max(win[1], d1), min(win[2], c0), max(win[3], c1))
        j0, j1, i0, i1 = win
        if j0 < 0 or i0 < 0 or j1 > self.fine.shape[0] or i1 > self.fine.shape[1]:
            return (dict(row, skipped="the window leaves the map"),) + none
        return row, m, plate, shut, floor, band, banked, win

    def hold_of(self, m):
        return self.holds.get((m["room"], m["side"])) if m.get("hidden") else None

    def stands_in(self, win):
        j0, j1, i0, i1 = win
        return [(oid, c) for oid, c in self.cores if c[1] > i0 and c[0] < i1 and c[3] > j0 and c[2] < j1]

    def region(self, m):
        win = self.plan(m)[-1]
        if win is None:
            return {}
        j0, j1, i0, i1 = win
        for _oid, (c0, c1, d0, d1) in self.stands_in(win):
            j0, j1, i0, i1 = min(j0, d0), max(j1, d1), min(i0, c0), max(i1, c1)
        return {"fine": (j0, j1, i0, i1), "held": win}

    def compute(self, m_given):
        hold, win = self.hold_of(m_given), self.plan(m_given)[-1]
        if not hold or win is None:
            return self.compute_on(m_given)
        with land_mask.put_back(self.fine, win):
            hold[1](self.fine)
            return self.compute_on(m_given)

    def compute_on(self, m_given):
        row, m, plate, shut, floor, band, banked, win = self.plan(m_given)
        if win is None:
            return {"row": row}
        fine, box, roof, pieces = self.fine, self.box, self.roof, self.pieces
        j0, j1, i0, i1 = win
        w_ = self.wet[j0:j1, i0:i1]
        l_ = None if self.level is None else self.level[j0:j1, i0:i1]
        water = plate.get("water") is not None
        shore = 0 if banked else SHORE_ROCK if water else SHORE_DRY
        strip = dist_points(w_, shore + 1) <= shore
        across = across_of(m)
        near = near_rows(self.corridors, self.boxes, win, box)
        own = [r for r in near if {str(r[0]), str(r[1])} == {str(m["room"]), across}]
        fallen = falls_onto(self.drops, self.plates, str(m["room"]), floor)
        walks = corridor_lines([r for r in near if r not in own and {str(r[0]), str(r[1])} not in fallen], win, box)
        if self.ways is not None:
            walks = walks | self.ways[j0:j1, i0:i1]
        for owner, (a0, a1, b0, b1), mask in self.mouth_doors or ():
            if owner != (str(m["room"]), m["side"]) and a1 > j0 and a0 < j1 and b1 > i0 and b0 < i1:
                y0, y1, x0, x1 = max(a0, j0), min(a1, j1), max(b0, i0), min(b1, i1)
                walks = walks.copy()
                walks[y0 - j0:y1 - j0, x0 - i0:x1 - i0] |= mask[y0 - a0:y1 - a0, x0 - b0:x1 - b0]
        own_walk = corridor_lines(own, win, box) if own else np.zeros(w_.shape, bool)
        prior = self.held[j0:j1, i0:i1]
        keep = strip | walks | prior | own_walk
        parts = {"water": w_ if water else strip, "walk": walks, "mouth": prior.copy()}
        beyond = beyond_of(m, plate, self.plates, self.index)
        stands = []
        others = walks.copy()
        for oid, (c0, c1, d0, d1) in self.stands_in(win):
            if banked and oid == m["room"]:
                continue
            mask = np.zeros(keep.shape, bool)
            mask[max(d0 - j0, 0):d1 - j0, max(c0 - i0, 0):c1 - i0] = True
            if str(oid) != str(m["room"]):
                others |= mask
            if str(oid) == across and across != beyond:
                continue
            stands.append((mask, float(np.median(fine[d0:d1, c0:c1])), str(oid) == str(m["room"])))
        before = fine[j0:j1, i0:i1].copy()
        part_ = None if self.canyon is None else canyon_sunk(self.canyon[j0:j1, i0:i1], fine[j0:j1, i0:i1], floor)
        out = {"row": row, "win": win, "before": before, "part": part_, "floor": floor, "shut": shut}
        key = "%s:%s" % (m["room"], m["side"])
        if pieces is not None:
            dig = digest_of(m, plate, win, box, before, keep, stands, walks, band, parts, roof[j0:j1, i0:i1], part_, others,
                            banked, shut, floor, w_, l_, row)
            data = pieces.find(key, dig)
            out.update(key=key, dig=dig, data=data)
            if data is not None:
                return out
        m_before = dict(m)
        first = not banked and mouth_relief.hill_first(m, plate, before, win, box)
        if first and band:
            new, bits, footprint, row = None, None, None, mouth_relief.unlaid_row(row)
        elif first:
            new, bits, row, footprint = self.hill(m, plate, win, box, keep, stands, walks, parts, part_, others)
        elif banked:
            new, bits, row, footprint = lay_bank(m, plate, fine[j0:j1, i0:i1], win, box, keep, stands, w_, roof[j0:j1, i0:i1], part_)
            if m.get("up") and "skipped" not in row and (new is None or "seat" not in row):
                new, bits, footprint, row = None, None, None, dict(row, skipped=UP_LOOSE)
                for k in ("unlaid", "unseated"):
                    row.pop(k, None)
        else:
            new, bits, row, footprint = lay(m, plate, fine[j0:j1, i0:i1], win, box, keep, stands, walks, band, parts, roof[j0:j1, i0:i1],
                                            part_, others, level=l_)
        rise = mouth_relief.rise_of(new, before, door_floor(plate)) if new is not None else 0.0
        flat = not first and new is not None and "unlaid" not in row and m["value"] in RAISING and not shut and \
            mouth_relief.alone_at(m, plate, before, win, box, rise)
        if flat and not band:
            new, bits, row, footprint = self.hill(m, plate, win, box, keep, stands, walks, parts, part_, others)
        elif flat:
            new, row = None, mouth_relief.unlaid_row(row)
        touched = None if np.array_equal(fine[j0:j1, i0:i1], before, equal_nan=True) else fine[j0:j1, i0:i1].copy()
        out["payload"] = (new, bits, row, footprint, others, touched, {k: v for k, v in m.items() if k not in m_before or v is not m_before[k]})
        return out

    def hill(self, m, plate, win, box, keep, stands, walks, parts, part_, others):
        j0, j1, i0, i1 = win
        level = None if self.level is None else self.level[j0:j1, i0:i1]
        new, bits, row, footprint = lay(dict(m, value="hump", hill=True), plate, self.fine[j0:j1, i0:i1], win, box, keep, stands, walks,
                                        False, parts, self.roof[j0:j1, i0:i1], part_, others, level=level)
        return new, bits, dict(row, hill=True), footprint

    def commit(self, m, out):
        if not m.get("hidden"):
            self.commit_on(m, out)
            return
        hold = self.hold_of(m)
        win = out.get("win") or (hold[0] if hold else None)
        if win is None:
            self.commit_on(m, out)
        else:
            apart = mouth_patch.Window(win, self.fine, self.cuts, self.rock)
            if hold:
                hold[1](self.fine)
            self.commit_on(m, out)
            self.rows[-1]["patch"] = apart.patch(runs_text(self.rows[-1].get("footprint") or ()))
        self.rows[-1]["hidden"] = True

    def commit_on(self, m, out):
        row = out["row"]
        if "win" not in out:
            self.rows.append(row)
            return
        fine = self.fine
        j0, j1, i0, i1 = win = out["win"]
        before, part_, floor = out["before"], out["part"], out["floor"]
        if self.pieces is not None:
            payload = self.pieces.took(out["key"], out["data"])
            if payload is None:
                payload = out["payload"]
                self.pieces.put(out["key"], out["dig"], payload)
        else:
            payload = out["payload"]
        new, bits, row, footprint, others, touched, m_after = payload
        if touched is not None:
            land_mask.lay_window(fine, win, touched)
        if not out["shut"]:
            m.update(m_after)
        self.rows.append(row)
        if new is None or "skipped" in row or "unlaid" in row:
            return
        row["moved_others"] = int((others & (np.abs(new.astype(np.float64) - before) > 0.05)).sum())
        cut = bits is not None and self.cuts is not None and bits.any()
        if cut:
            merge_cuts(self.cuts[j0:j1, i0:i1], bits)
        keep = self.held[j0:j1, i0:i1] | others
        land_mask.write(fine, new, win=win, keep=keep if footprint is None else keep | footprint, cuts=self.cuts, own_only=True)
        if footprint is not None:
            self.held[j0:j1, i0:i1] |= ring(footprint)
            row["footprint"] = runs_of(footprint, j0, i0)
            raised = mouth_relief.raised_mask(new, before)
            if raised.any():
                row["raised"] = runs_of(raised, j0, i0)
            stood = stood_of(footprint, new, before, floor)
            if stood.any():
                row["stood"] = runs_of(stood, j0, i0)
            beside = ring(footprint) & ~footprint & (part_ > 0 if part_ is not None else False)
            row["canyon"] = {str(k): runs_of(beside & (part_ == k), j0, i0) for k in (abrupt_face.BED, abrupt_face.WALL, abrupt_face.LIP) if (beside & (part_ == k)).any()}
        if cut and m["value"] in ROCK and self.rock is not None:
            rock_texels(fine, self.rock, win)
        self.laid += 1


def _lay_all(mouths, plates, fine, box, wet, cores, corridors, cuts, rock, roof, ways, mouth_doors, canyon, pieces=None, level=None,
             drops=frozenset(), holds=None):
    from bake.shared import piece_runner
    pass_ = _Laying(plates, fine, box, wet, cores, corridors, cuts, rock, roof, ways, mouth_doors, canyon, pieces, level, drops, holds)
    if pieces is not None:
        pieces.preload()
    piece_runner.in_order("mouth_land", mouths, pass_.region, pass_.compute, pass_.commit, {"fine": fine, "held": pass_.held})
    return pass_.rows, pass_.laid


def report_path():
    from bake.shared import paths as store_paths
    return os.path.join(store_paths.reports("world-bake"), "mouth_land.json")


SEATS = "mouth_seats.json"


def write_seats(world, rows, looks=None, sites=None, doorways=None):
    """Each laid mouth's seat ([out, along] or [out, along, step]: units past the room's side, units along it from its middle, and the height
    of a neighbour's step that is the pocket's back wall, E20) into the world folder's SEATS, by
    "room:side" (the room outside, the side's name): the land stage's own file, never the edge stage's table (one writer a file). A mouth
    with no seat (skipped for a walk, off the land, or no foot at or past the side) has none; land that already stood high enough holds one.
    Also `laid`: each laid mouth's footprint as fine-grid runs "j:i_from-i_to ..." (i_to excluded; the side bake reads it once: laid_of()), `raised`
    all the land each raised, past its footprint too (as runs; the census's round, FIX.548), `band` the mouths
    laid as a lip on the side line, `moved_others`: the points of other rooms' stand areas and walks the mouths moved (0, E12), `unlaid`:
    the mouths on the land with nothing laid, each with its reason (UNLAID: no pocket, no seat: the game stands the inset at the side line;
    E14's, E20's census) and `tilted` those whose plate tilts more than LIP off the door's floor at the side or whose threshold was cut more
    than LIP (E15's, E20's census: laid at the door's floor all the same), `crawl` the seated crawl openings (CRAWL_KINDS: the game's inset
    draws the low opening, CaveMouth.crawl_of()), `frames` each seated mouth's frame model, its scale and its leaf, or a bare opening
    (bake/planes/mouth_frames.py frames_of()), `frame_none_fits` those no model fits (the game's plain frame), `banks` mouth_water.up_banks() (FIX.636)."""
    names = vocab.names(4)
    hidden = [r for r in rows if r.get("hidden")]
    every, rows = rows, [r for r in rows if not r.get("hidden")]
    theirs = {mouth_patch.apart(k): v for k, v in land_of(hidden).items()}
    doorways = doorways or {}
    theirs.update({mouth_patch.HIDDEN: sorted(["%s:%s" % (r["room"], names[r["side"]]) for r in hidden] + list(doorways)),
                   mouth_patch.KEY: dict(sorted([("%s:%s" % (r["room"], names[r["side"]]), r["patch"]) for r in hidden if r.get("patch")]
                                                + list(doorways.items())))})
    ours, rows = land_of(rows), every
    seats = {"%s:%s" % (r["room"], names[r["side"]]): r["seat"] for r in rows if "seat" in r}
    unlaid = {"%s:%s" % (r["room"], names[r["side"]]): r["unlaid"] for r in rows if "unlaid" in r}
    tilt = sorted("%s:%s" % (r["room"], names[r["side"]]) for r in rows if r.get("tilted"))
    crawl = sorted("%s:%s" % (r["room"], names[r["side"]]) for r in rows if r.get("crawl") and "seat" in r)
    frames, none_fits = mouth_frames.frames_of(rows, looks or {})
    hill = sorted("%s:%s" % (r["room"], names[r["side"]]) for r in rows if r.get("hill") and r.get("footprint"))
    world.dump(SEATS, {"tool": "bake/planes/mouth_land.py", "seats": dict(sorted(seats.items())), "band": sorted("%s:%s" % (r["room"], names[r["side"]])
               for r in rows if r.get("band") and r.get("footprint")), "moved_others": sum(int(r.get("moved_others", 0)) for r in rows),
               **ours, **(theirs if hidden or doorways else {}), "unlaid": dict(sorted(unlaid.items())), "tilted": tilt, "crawl": crawl,
               "frames": frames, "frame_none_fits": none_fits, "hill": hill, "banks": mouth_water.up_banks(sites)}, end="\n", indent="\t", ensure_ascii=False)
    return len(seats)


def runs_text(runs):
    return " ".join("%d:%d-%d" % tuple(t) for t in runs)


def land_of(rows):
    """{`laid`, `canyon`, `stood`, `raised`} of the laid rows, each {"room:side": runs} (mouth_seats.json's)."""
    names = vocab.names(4)
    text = runs_text
    of = {"%s:%s" % (r["room"], names[r["side"]]): r for r in rows if r.get("footprint")}
    return {"laid": {k: text(r["footprint"]) for k, r in sorted(of.items())},
            "canyon": {k: {p: text(v) for p, v in r["canyon"].items()} for k, r in sorted(of.items()) if r.get("canyon")},
            "stood": {k: text(r["stood"]) for k, r in sorted(of.items()) if r.get("stood")},
            "raised": {k: text(r["raised"]) for k, r in sorted(of.items()) if r.get("raised")}}


def laid_check(world, fine, plates, box, mouths):
    """The mouths' check (bake/planes/mouth_faults.py) on the land as just laid, written to mouth_seats.json `faults_laid` ({way key:
    why}): the contract --verify holds the final land to (no later pass breaks a laid mouth; Held), read as the world stores it (stored())."""
    from bake.planes.mouth_faults import mouth_faults
    doc = world.load(SEATS)
    _checked, faults = mouth_faults(mouth_relief.as_laid(checked_mouths(mouths, doc), doc), plates,
                              stored(mouth_patch.found_land(fine, doc)), box, doc.get("seats", {}), None, set(doc.get("unlaid", {})),
                                    {m["key"] for m in mouths if m.get("crawl")}, doc.get("frames"))
    doc["faults_laid"] = dict(sorted(faults))
    world.dump(SEATS, doc, end="\n", indent="\t", ensure_ascii=False)
    return doc["faults_laid"]


def finish(world, fine, plates, box, held=None):
    """The hidden mouths' patches held to the finished land (mouth_patch.finish()), in mouth_seats.json: the join's last word on them."""
    doc = world.load(SEATS)
    if doc.get(mouth_patch.KEY):
        mouth_patch.finish(doc, fine, deck_roof(plates, box, fine.shape), held)
        world.dump(SEATS, doc, end="\n", indent="\t", ensure_ascii=False)


def edges_of(world):
    """The edge table's edges in the world folder (edges.json.gz, a bake input), [] without it."""
    if not world.exists("edges.json.gz"):
        return []
    edges = [dict(e, portal=dict(e["portal"])) if isinstance(e.get("portal"), dict) and "gem" in e["portal"] else e
             for e in world.parsed("edges.json.gz").get("edges", [])]
    return gem_fronts.fitted(edges, world.load("surface.json") if world.exists("surface.json") else None)


def apply(world, say=print, fine=None, wet=None, doors=None, canyon=None, pieces=None, people=None, level=None, threshold=None):
    """Every raising and bank mouth on the world folder's land, in place (a WorldFolder or its path). Returns the counts. The join
    (tools/planes_join.py) passes its land `fine` (float32, changed in place, not written: the join writes it) and its water `wet` (bool):
    the mouths are laid there once the rooms of water stand at their reaches' levels and the closed sides' banks and the beds are made (the
    floors they ship at: 12361 N's water rose 0.5 after a mouth laid before the join), and held from there on (Held). After laying, the
    mouths' own check (bake/planes/mouth_faults.py) is written to mouth_seats.json `faults_laid`: --verify's on the final land must equal it.
    `doors`: the portals' doors (bake/edges/door_sites.py doors_of(), held before the mouths): the thresholds of all but the mouths' own are kept
    (7642 N's door beside 7645 N's mouth, the bake re-check). `canyon`: the join's abrupt_face.Guard (FEAT.227): the mouth owns the land
    behind its room (Fable E7/E12): the canyon's points in a laid footprint are let go, the rest are its own cliff (lay_all()). `pieces`:
    bake/join_pieces.Patches, each mouth's laying an object (_lay_all(), FEAT.517 R2 A). `people`: {MMapper id: people} of the people step's
    file (bake/inputs/folk.py ids_of()), the building fronts' cultures. `level`: the join's water reach levels over the grid (NaN where
    dry), from the same water as `wet`; a standalone run reads them from water.json and water.bin (water_levels()). `threshold(fine,
    door)`: the doors' hold on one door (the join's door_sites.hold()), which the hidden mouths' doors get in their patches alone."""
    from bake.planes import planes_faces as pf
    from bake.shared.world_io import as_folder, read_raster
    world = as_folder(world)
    edges = edges_of(world)
    sites = world.load("sites.json") if world.exists("sites.json") else None
    mouths = seated_mouths(edges, sites)
    crawl = crawl_ways(sites)
    looks = mouth_frames.mouth_looks(sites)
    falls = mouth_water.falls_sides()
    for m in mouths:
        m["crawl"], m["falls"], m["look"] = m["key"] in crawl, falls.get(str(m["room"])) == m["side"], looks.get(m["key"], {})
    if not mouths:
        write_seats(world, [], sites=sites)
        say("mouth land: no raising or bank mouth (edges.json.gz without `portal.mouth`, or none)")
        return {"mouths": 0}
    meta = world.load("world.json")
    box = meta["box"]
    given = fine is not None
    if not given:
        fine = np.array(load_fine(world)).astype(np.float32)
    cspec, rspec = meta["surface"]["cuts"], meta["surface"]["rock"]
    cuts = read_raster(world, cspec).copy()
    rock = read_raster(world, rspec, np.uint8, 2).copy()
    plates = world.load(meta["surface"]["document"])["plates"]
    heights = world.load("heights.json")
    if wet is None:
        wet = water_surface(world, fine) > fine + 0.05
    wet = wet.copy()
    if world.exists("sea_mask.json"):
        sm = world.load("sea_mask.json")
        sea = read_raster(world, sm) > 0
        k = fine.shape[0] // sm["height"]
        wet |= np.repeat(np.repeat(sea, k, 0), k, 1)[:fine.shape[0], :fine.shape[1]]
    cores = [(str(k), tuple(int(v) for v in r["core"])) for k, r in heights["rooms"].items() if len(r.get("core") or ()) == 4]
    surface = surface_of(world)
    corridors = surface["corridor_rows"] if surface else []
    ways = mouth_doors = None
    if doors:
        from bake.edges import door_sites as doors_
        own = {(m["room"], m["side"]) for m in mouths}
        others = [d for d in doors if (str(d["room"]), SIDES.get(d["side"], d["side"])) not in own]
        ways = doors_.whole_mask(fine.shape, box, others, heights["rooms"])
        mouth_doors = [((str(d["room"]), SIDES.get(d["side"], d["side"])), win, mask) for d, win, mask
                       in doors_.whole_masks(fine.shape, box, [d for d in doors if (str(d["room"]), SIDES.get(d["side"], d["side"])) in own],
                                             heights["rooms"])]
    else:
        mouth_doors = None
    holds = None if threshold is None else hidden_thresholds(fine.shape, box, doors, hidden_places(edges), heights["rooms"], threshold)
    doorways = doorway_patches(fine, holds or {}, mouths)
    rows, laid = lay_all(mouths, plates, fine, box, wet, cores, corridors, cuts, rock, ways=ways, mouth_doors=mouth_doors,
                         canyon=None if canyon is None else np.where(canyon.mask, canyon.part, 0).astype(np.int8), pieces=pieces,
                         level=water_levels(world, fine.shape) if level is None else level, drops=drops_of(edges),
                         holds=holds)
    seated = write_seats(world, rows, looks, sites, doorways)
    if canyon is not None:
        canyon.release(laid_mask(world, fine.shape))
    building_fronts.apply(world, edges, rows, mouths, plates, fine, box, wet, cores, corridors, doors, heights, sites, people, say)
    from bake.planes import mouth_choice, small_seats
    mouth_choice.write_drawn(world, edges, falls, say=say)
    small_seats.seat_knobs(world, edges, plates, fine, box, wet, cores, corridors, sites, say)
    framed = world.load(SEATS)
    say("mouth land: frames: %d models picked, frame: none fits %d" % (len(framed.get("frames", {})), len(framed.get("frame_none_fits", []))))
    laid_check(world, fine, plates, box, mouths)
    if not given:
        finish(world, fine, plates, box)
        world.put_fine(fine, meta)
    world.put_raster(cspec["file"], cuts, 6)
    world.put_raster(rspec["file"], rock, 6)
    world.dump("world.json", meta, indent="\t", ensure_ascii=False)
    path = report_path()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        json.dump({"tool": "bake/planes/mouth_land.py", "mouths": [{k: v for k, v in r.items() if k not in ("footprint", "patch")} for r in rows]},
                  handle, indent=1)
        handle.write("\n")
    why = {}
    for r in rows:
        for k in ("skipped", "unlaid"):
            if k in r:
                why[str(r[k])] = why.get(str(r[k]), 0) + 1
    moved = sum(int(r.get("moved_others", 0)) for r in rows)
    band = sum(1 for r in rows if r.get("band") and "skipped" not in r)
    tilt = sum(1 for r in rows if r.get("tilted"))
    unseated = sum(1 for r in rows if "unseated" in r)
    say("mouth land: %d raising and bank mouths, %d laid (%d as a lip on the side line), %d seated, %d unseated (the pocket does not hold), "
        "%d tilted, %d with a bar left on the way in, other rooms' points moved %d, skipped %s"
        % (len(mouths), laid, band, seated, unseated, tilt, sum(1 for r in rows if "barred" in r), moved, json.dumps(why, sort_keys=True)))
    return {"mouths": len(mouths), "laid": laid, "band": band, "seated": seated, "unseated": unseated, "tilted": tilt, "moved_others": moved,
            "skipped": why}


from bake.planes.mouth_held import Held, laid_mask, laid_of, ring, runs_of, stored  # noqa: E402,F401
from bake.planes.mouth_body import HOLLOW_LEFT, blunt, canyon_rim, canyon_sunk, close_hollows, floor_points, mouth_rim, rim_steps, stood_of  # noqa: E402,F401
from bake.planes.mouth_deck import deck_roof, own_deck, roofed, under_roof  # noqa: E402,F401
from bake.water.mouth_water import SHORE_BAND, shore_of  # noqa: E402,F401
from bake.planes.mouth_choice import RIM_EASE, SET_IN, grade, hand_seats, rim_margin, seats_to_try  # noqa: E402,F401
from bake.planes import mouth_sunk  # noqa: E402
from bake.planes.mouth_grid import corridor_lines, off_line, rock_texels  # noqa: E402,F401

"""The land at the cave mouths (FEAT.224 step C): the rock, outcrop or knoll a mouth is set into, stamped behind the side by the bake.

The edge bake decides what a cave's mouth sits in (edges.json.gz, each portal way's `portal.mouth`, src/shared/rooms/door_look.gd mouth_of():
the user's rule: a mouth is embedded in the world, in solid rock, a cliff wall, a hill or under rock, never a hole in flat ground). This
stage lays that land where the game once asked "does the land rise here?" (CaveMouth.rises()): on the cell beyond the room's side,
after the word cliffs and before the join (tools/planes_faces_stage.py), it raises

  rock_face  the rock across the whole side: a cut face on a wandering foot line, held, its back falling away, its ends easing out
             and its top broken (joins the word cliffs round it: the same line, bake/face_line.py);
  outcrop    a knob of rock, an ellipse warped by a noise, a steep cut front, a broken top;
  fissure    the same, narrower and taller;
  hump       a grassy knoll, the same outline, rounded, rock only round the opening (no cut, no rock paint).
  bank       nothing raised: an opening in a water room's shore, the terrace (below) cut into the shore at the water's level (lay_bank()).

A mouth never needs the cell beyond (E12, 2026-11-12). Where that cell holds another room (taken_beyond(): the plates say so), the stamp's
depth mode is the BAND: whatever the value, its body is a thin lip ON the side line between the two rooms (the sides' own band, BAND_FOOT to
BAND_DEPTH past the side, the length of the side), raised only where the neighbour's land does not already stand RISE over the cave room's
floor, never on another room's stand area or a walk; the terrace before it as for any mouth, the opening facing the cave's room. A rock
value's lip is cut rock, a hump's or a bank's earth. The side bake holds that closure side under `mouth` (the footprint, mouth_seats.json
`laid`; bake/side_small.py under_mouth()): one stage draws that rock.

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
of the cell beyond stands RISE or more over it (bake/verify.py verify_mouth_land(), the rule the game's CaveMouth.rises() asked). Water and its shore strip, the walks and the other rooms' stand areas are left as they are
(the masks tools/word_cliffs.py uses: the water surface, the walks' corridors, the cone off a stand area). Pure functions on arrays
(lay(), shape()) and apply() on a world folder; the seats the game sets the openings at are its own output, mouth_seats.json in the
world folder (SEATS), and the report is mouth_land.json beside word_cliffs.json."""
from __future__ import annotations

import functools
import gzip
import json
import math
import os

import numpy as np

from bake import abrupt_face, building_fronts, face_line, gem_fronts, land_codecs, mouth_frames, mouth_relief, mouth_water, vocab
from bake.grid import FINE, UNIT, east_cells, north_cells
from bake.noise import smoothstep, value_noise

RAISING = ("rock_face", "outcrop", "fissure", "hump")
ROCK = ("rock_face", "outcrop", "fissure")          # the values that are rock (cut faces, rock paint); a hump is earth
BANK = "bank"                                       # an opening in a water room's shore: no stamp, a terrace at the water's level (lay_bank())
SEATED = RAISING + (BANK,)                          # the values this stage seats (mouth_seats.json; CaveMouth.SEATED)
from bake.grid import LEVEL_HEIGHT  # noqa: E402  (FIX.800: the one home; src/shared/*/grid.gd LEVEL_HEIGHT)
RISE = LEVEL_HEIGHT * 0.66                          # units: the land behind the way stands this far over the floor (CaveMouth.RISE)
LIP = 1.0                                           # units: the land just past the room's edge stands at most this over its floor
TOLERANCE = 0.1                                     # units: the land is stored in half floats

from bake.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home; units to a cell)
FOOT_MID = 3.4                                      # units past the side where the foot line stands on average ...
FOOT_SHARE = 0.4                                    # ... wandering by this share of face_line's meander (3.5 units): 2.0 to 4.8 past
FOOT_LEAST = 1.8                                    # units: nothing is raised nearer the side (the front stays at the floor)
HEIGHTS = {"rock_face": 12.0, "outcrop": 8.0, "fissure": 9.0, "hump": 6.0}   # a cut face holds the opening (about 3.5 high) with rock over it: 3 or more
CRAG = {"rock_face": 1.2, "outcrop": 1.2, "fissure": 1.2, "hump": 0.25}    # units of the noise on the top (no level crest)
HELD = 10.0                                         # units a rock face holds its height past the foot
BACK = 0.75                                         # units a unit its back falls away
BACK_REACH = 12.0                                   # units over which the stamp's weight dies past its held depth
END = 0.3                                           # a rock face's ends ease over this share of its side ... (word_cliffs END)
END_SLOPE = 1.6                                     # ... and at least this many units a unit of height
FRONT = 0.12                                        # the share of an outline's radius over which the front rises (steep: a cut)
KNOLL = 0.9                                         # a hump rises over this share of its radius (rounded)
OUTLINE = {                                         # value: (half width along the side, half depth, warp of the outline)
    "outcrop": (7.0, 5.5, 0.22), "fissure": (4.5, 5.5, 0.22), "hump": (9.5, 8.0, 0.12)}
CENTRE = {"outcrop": 9.2, "fissure": 9.2, "hump": 10.4}         # units past the side: the outline's middle
CONE = 1.5                                          # units a unit: the most the stamp rises over another room's stand area
CONE_REACH = 16                                     # points off a stand area within which the cone holds
EASE = 4                                            # points over which walks and water ease into the stamp
SHORE_ROCK = 1                                      # points of a shore strip beside water at a water room: the face comes down to the water (18518, E20)
SHORE_DRY = 2                                       # ... and beside a dry room: its pocket is never cut nearer the water
APRON = 0.8                                         # a knoll's skirt: the land below the floor is built up from below by this much a unit toward the knoll
APRON_REACH = 14.0                                  # units outside the knoll's outline the skirt reaches
POCKET_WIDTH = 2.6 + 1.0                            # units: the pocket the game's inset fills (E13): PortalIcon.INSET_WIDTH and its frame ...
POCKET_DEPTH = 0.6 - 0.2 + 0.25                     # ... and deep only to the plate (PortalIcon.INSET_DARK + CaveMouth.SEAT_FRONT) and a crossing of the cuts (2/8): the hill behind the plate whole (MAPEDIT.887, 892, FIX.531)
POCKET_HALF = POCKET_WIDTH / 2.0
BODY_DEPTH = 0.6 + 1.6 + 0.5                        # units: the depth the body round a pocket is sized for (body_lift(), E21: as before the cut ended at the plate)
INSET_HEIGHT = 3.3                                  # units: PortalIcon.INSET_HEIGHT, the opening; a neighbour's step this high is the pocket's back wall (E20)
CRAWL_KINDS = ("culvert", "burrow")                 # the site's entrance kinds of the crawl size (the user, 2026-11-12: Under the Dike, 4957 E): a low
CRAWL_HEIGHT = 1.8                                  # ... opening (CaveMouth.CRAWL_SIZE), its pocket's walls and face only this and rock over it high
CRAWL_TOP = CRAWL_HEIGHT + 0.3                      # (CRAWL_TOP, in place of BAND_HEIGHT; a neighbour's step this high is its back wall)
SLIDE_BACK = CELL / 8.0                             # units: the pocket's front slides back at most one point into the own cell (E20)
SLIDE_STEP = 1.0                                    # units a step of that slide ...
ALONG_STEP = 2.0                                    # ... and of the slide along the side (E20: nearest first)
BAND_IN = SLIDE_BACK + 2.0                          # units inside the side the band's cones give way (a slid pocket's threshold: MOUTH_IN)
WATER_REACH = 12.0                                  # units past the side a water room's pocket may go up its water (E20)
UNLAID = {                                          # why a mouth has no pocket (mouth_seats.json `unlaid`, E20): the land there is another's
    "water": "water before the side",
    "walk": "a walk across",
    "stand": "two stand areas meet at the line",
    "mouth": "another mouth's ground",
    "tear": "would tear the land",                   # every seat's footprint would step more than the face's height at its rim (E21)
    "dip": "the threshold lies below the floor",     # every free seat's threshold a deck or a pass let OPEN_LOW under the floor (E22)
    "land": "the room has no plate on the land",     # its way is under the land (a cave's or the water's room under it, 11091 under Watery
                                                     # Cave's lake): no model stands on the land over it, a plain way of the room's side
    "under": "under the water",                      # a water room's mouth never seated by mouth_water's rule (excluded()): its room is
    "falls": "behind a waterfall",                   # under the surface, the way passes behind a waterfall, its room is under a bridge's
    "bridge": "under a bridge",                      # deck
    "moves": "would move another's land",            # every seat that holds moves another room's stand area or a walk (E12)
    "flat": mouth_relief.ALONE,                      # the land round is flat: a raise there stands alone (FIX.548, mouth_relief.py)
}
OPEN_LOW = 0.5 - TOLERANCE                          # units the threshold may lie under the floor (entrances_smoke's OPEN_LIMIT: the player walks up to it)
DIPS = "the threshold dips"                          # (pocket_fault()'s words for it: lay() slides on, E22)
EDGE = 0.01                                         # units: a point on a pocket's bound line counts to the side `inside` gives it
POCKET_RIM = 2.0                                    # units of wall either side of the pocket (a point), raised with its back
BODY_SPREAD = 1.8                                   # the body a pocket is cut into (body_lift(), E21): its outline's half width and back over the walls' ...
BODY_FRONT = 4.2                                    # ... its reach before the walls' middle (units: the front corners of the walls inside it) ...
BODY_WARP = 0.12                                    # ... the warp of its outline ...
BODY_SKIRT = 0.35                                   # ... and the share of its radius over which it eases into the land round it (rock) ...
BODY_SKIRT_EARTH = 0.9                              # ... (an earth knoll's: a grassy rise)
BODY_ROUND = 4.0                                    # a snug body's outline behind its middle (body_lift()'s `snug`): this norm, a rounded box
WALK_SHARE = 0.15                                   # the share of the stamp's body a walk may take; more, and the mouth is skipped
CUT_LEAST = 1.5                                     # units: a step this high across the foot line is a cut
TERRACE_WARP = 1.3                                  # units a terrace's outline wanders by (a noise, each flank its own): never a straight cell line
TERRACE_NARROW = 0.3                                # a terrace narrows by this share from its open end to its back
TERRACE_LEAST = 2.0                                 # units: its narrowest half width ...
TERRACE_MARGIN = 0.4                                # ... and a mouth's: its frame's half width and this (no flank rises before the frame, 2783 W)
FACE_LEAST = RISE + TOLERANCE                       # units over the floor the face behind a terrace's back stands (the rule's RISE, the half floats' room) ...
FACE_DEPTH = 3.0                                    # ... over this many units behind it
APRON_LEN = 3.0                                     # units before a terrace's open end over which the land eases from the floor to its own
MOUTH_HALF = 4.0                                    # units: a mouth's terrace half width (the opening is 4.6 wide; the seat's band lies well in it)
MOUTH_IN = 2.0                                      # units a mouth's terrace reaches into the room (no straight lip on the side line)
PAD = 14.0                                          # units either side of the side the window reaches
WINDOW_IN = 0.5                                     # cells into the room it reaches (a pocket slid back and its body's front, E21)
BANK_IN = 8.0                                       # units into a bank mouth's water room its window reaches (the shore may lie inside the room)
BANK_BACK = 1.5                                     # units past the shore a bank mouth's terrace is cut into the land (its back, where the face rises)
BAND_FOOT = 1.5                                     # units past the side where a band lip's foot stands (E12: the lip lies on the side line; a
                                                    # point's spacing is 2, so a foot nearer the side reads inside the room) ...
BAND_DEPTH = 5.0                                    # ... and where its back has come down again: 3.5 units across, the sides' band
BAND_HEIGHT = LEVEL_HEIGHT                          # units a band lip stands over the floor (the opening, 3.3, with rock over it)
BAND_CRAG = 0.4                                     # units of the noise on a lip's top
BAND_END = 3.0                                      # units past the side's ends over which a lip eases out
FOOTPRINT_LIFT = 0.5                                # units: a band lip's footprint is where it lifts this much (with the terrace and its face)
SIDES = dict(vocab.letters(4), **{letter: letter for letter in vocab.letters(4).values()})   # name or letter -> letter (directions.json)


def mouths_of(edges, values=RAISING):
    """The mouths of an edge table (edges.json.gz's `edges`) whose value is one of `values` (the raising ones; SEATED for this stage): one per
    (room outside, side), [{key, room, side, value}]."""
    out, seen = [], set()
    for e in edges:
        p = e.get("portal") or {}
        value = p.get("mouth", "")
        face = p.get("face")
        if e.get("way_kind") != "portal" or value not in values or face not in ("a", "b"):
            continue
        letter = SIDES.get(str(e.get("dir_" + face, "")).lower())
        room = str(e.get(face, ""))
        if letter is None or not room or (room, letter) in seen:
            continue
        seen.add((room, letter))
        hand = p.get("hand_front") or {}       # a hand's site set into its room (`inside`): lay()'s last seat, MAPEDIT.606
        out.append(dict({"key": e.get("key", ""), "room": room, "side": letter, "value": value, "ground": mouth_water.own_class(e, face)},
                        **({"hand": hand} if hand.get("inside") else {}),
                        **({"along": float(hand["along"])} if "along" in hand else {})))     # where a hand stood it on the side (FIX.555)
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
    """The mouths of `mouths` the mouths' check holds (bake/verify.py mouth_faults(), laid_check()): every edge's; a way up out of a river only
    where its seat was laid (`doc` seats): one with none is the rock at the water, no mouth of the land's (up_bank_mouths())."""
    names = vocab.names(4)
    seats = doc.get("seats") or {}
    return [m for m in mouths if not m.get("up") or "%s:%s" % (m["room"], names[m["side"]]) in seats]


def mouth_floor(m, plate):
    """The floor the mouth `m` is cut at: its door's floor (door_floor()), and a way up out of a river's sill over it (its water, FIX.645)."""
    return door_floor(plate) + float(m.get("sill", 0.0))


def crawl_ways(sites):
    """The way keys of the crawl size (CRAWL_KINDS) in a sites.json document (bake/sites.py: each space's sites and their entrances, the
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
    moves the plate's point `c` off it (bake/planes_faces.py: to the middle of the room's core, up to 5/16 cell off where a portal's face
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
    """The foot line past the side, in units, on the natural face line (bake/face_line.py: the one line the word cliffs and the sides
    round the corner read too), kept FOOT_LEAST or more from the side."""
    return np.maximum(FOOT_MID + FOOT_SHARE * face_line.toward(ex * CELL, ny * CELL, letter), FOOT_LEAST)


def shape(value, key, out, along, run, hgt_scale=1.0, ex=None, ny=None, letter="n", band=False):
    """(lift, phi) over the room's floor at points (out, along in units from the side and its middle): the stamp's height, and a field
    that is positive inside it and zero on its foot (the cut crosses there). `run`: the side's length. `band`: the depth mode where the cell
    beyond is another room's (E12): for every value a lip on the side line, BAND_FOOT to BAND_DEPTH past it along the whole side. Pure."""
    sa, sb = seed_of(key)
    top = (value_noise(out / 6.0 + sa, along / 6.0 + sb) - 0.5) * 2.0
    if band:
        phi = out - BAND_FOOT
        s = along + run / 2.0
        taper = smoothstep(-BAND_END, 0.0, s) * (1.0 - smoothstep(run, run + BAND_END, s))
        held = smoothstep(0.0, 1.0, phi) * (1.0 - smoothstep(BAND_DEPTH - BAND_FOOT - 1.5, BAND_DEPTH - BAND_FOOT, phi))
        lift = np.where(phi > 0.0, (BAND_HEIGHT * hgt_scale + BAND_CRAG * top) * taper * held, 0.0)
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
    phi = (1.0 - r) * o_ax                 # units of radius left: > 0 inside
    phi = np.where(out < FOOT_LEAST, -1.0, phi)
    inner = 1.0 - r
    if value == "hump":
        lift = (height + crag) * smoothstep(0.0, 1.0, inner / KNOLL)
        # the skirt: where the land falls away below the floor the knoll is built up from below, not left standing on a drop (5800 south)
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
    u = dx * fx + dy * fy                 # units before the back, toward the open end
    v = dx * fy - dy * fx                 # units across
    left = value_noise(u / 3.0 + sb + 31.0, v / 3.0 + sa) * 2.0 - 1.0
    right = value_noise(u / 3.0 + sa + 57.0, v / 3.0 + sb) * 2.0 - 1.0
    ends = value_noise(v / 2.5 + sa + 83.0, sb) * 2.0 - 1.0
    half = width / 2.0 * (1.0 - TERRACE_NARROW * np.clip(1.0 - u / max(depth, 1e-6), 0.0, 1.0))
    half = np.maximum(half + TERRACE_WARP * np.where(v >= 0.0, left, right), narrowest)
    back = TERRACE_WARP * 0.3 * ends                       # the back wanders a little (the seat's band reads it on the grid's lines)
    opened = depth * (1.0 + 0.15 * ends)
    within = np.abs(v) < narrowest                         # before the frame: never the face in front of the seat, never short of `depth`
    back, opened = np.where(within, np.minimum(back, 0.0), back), np.where(within, np.maximum(opened, depth + EDGE), opened)
    psi = np.minimum(np.minimum(half - np.abs(v), u - back), opened - u)
    floor = np.broadcast_to(np.asarray(floor, np.float64), land.shape)
    free = np.ones(land.shape, bool) if keep is None else ~keep
    lo = floor if least is None else np.maximum(floor, np.minimum(land, least))   # cut to the floor, but never under `least`; filled to the floor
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
    front = BODY_FRONT - wd / 2.0                       # units before the front the body reaches
    if snug:
        wa, wd = max(float(snug[0]), POCKET_HALF) + POCKET_RIM, float(snug[1]) + FACE_DEPTH
    centre = -wd / 2.0
    a = wa if snug else wa * BODY_SPREAD
    b = np.where(u > centre, front + wd / 2.0, wd / 2.0 * (1.0 if snug else BODY_SPREAD))
    warp = 1.0 + BODY_WARP * (value_noise(u / 4.0 + sa + 11.0, v / 4.0 + sb) * 2.0 - 1.0)
    p = np.where(u > centre, 2.0, BODY_ROUND if snug else 2.0)       # its front round as before: no corner reaches the room beside it
    r = (np.abs(v / a) ** p + np.abs((u - centre) / b) ** p) ** (1.0 / p) * warp
    skirt = BODY_SKIRT_EARTH if earth else BODY_SKIRT
    weight = 1.0 - smoothstep(1.0, 1.0 + skirt, r)
    height = top + 2.0 * TOLERANCE + crag * value_noise(u / 3.0 + sb + 5.0, v / 3.0 + sa)    # the half floats' and the later passes' room
    return height, weight


MOUND_FRONT = ALONG_STEP - POCKET_DEPTH             # units before the pocket's front the face reaches: the bare opening's floor row (mouth_sunk.sill_of())
MOUND_SLOPE = APRON                                 # the most the land falls off a bare opening's mound a unit (the knoll's skirt rate): never a wedge or a box edge
MOUND_ROUND = 1.46                                  # the dome's top ellipse over the rectangle it must hold (the face's row and the walls behind to the body's depth, the opening and POCKET_RIM)
MOUND_SKIRT = 6.0                                   # units: the skirt outside the top's ellipse, along the ray from its middle: a cosine bell down to the land round it
MOUND_BACK = 6.5                                    # units: the dome's plateau behind its middle
MOUND_FRONT_CAP = 0.05                              # units the land beside the trough stands under the opening's top (CLEAR) just before the face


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
    mid = MOUND_FRONT - ALONG_STEP                                           # the dome's middle: over the floor row and the row behind it (ms.walls_of())
    pf = ALONG_STEP * MOUND_ROUND                                        # the plateau's semi-axes: its ellipse holds the walls' rows beside the opening ...
    pb = MOUND_BACK                                          # ... reaches back behind the opening as far (a hill behind the face) ...
    pv = wa * MOUND_ROUND                                    # ... and holds the opening's width, POCKET_RIM either side
    rho = np.maximum(np.hypot((u - mid) / np.where(u > mid, pf, pb), v / pv), 1e-9)
    t = np.clip((1.0 - 1.0 / rho) * np.hypot(u - mid, v) / MOUND_SKIRT, 0.0, 1.0)       # the distance outside the ellipse along the ray from its middle
    full = float(top) + 2.0 * TOLERANCE
    dome = full * 0.5 * (1.0 + np.cos(np.pi * t))
    # beyond the cosine's end (t = 1) the land is built up to the floor's level and below it by the slope
    out = np.maximum((1.0 - 1.0 / rho) * np.hypot(u - mid, v) - MOUND_SKIRT, 0.0)
    dome = np.where(t >= 1.0, -MOUND_SLOPE * out, dome)
    # before the face: a smoothstep from just under the opening's top down to the floor, then on down by the slope
    run = 1.5 * (clear - MOUND_FRONT_CAP) / MOUND_SLOPE
    x = np.maximum(u - MOUND_FRONT, 0.0)
    fall = (clear - MOUND_FRONT_CAP) * (1.0 - smoothstep(0.0, 1.0, x / run)) - MOUND_SLOPE * np.maximum(x - run, 0.0)
    dome = dome + np.where(dome > 0.0, crag * value_noise(u / 3.0 + sb + 5.0, v / 3.0 + sa) * np.minimum(dome / full, 1.0), 0.0)
    height = np.where(u > MOUND_FRONT, np.minimum(dome, fall), dome)
    return height, (height > -40.0).astype(np.float64)


KNOLL_RIM = 1.0                                     # units of the knoll's crest beside a frame's edge (its sides under the land) ...
KNOLL_MIDDLE = 0.5                                  # ... its middle this many units behind the pocket's front (a round hill the opening is
                                                    # cut into, not a ridge along the face) ...
KNOLL_CROWN = 0.6                                   # ... and how much its middle stands over the walls' top (no level top)
KNOLL_STEEP = 1.4                                   # units a unit the knoll's flanks and back fall at their steepest (the cosine's middle,
                                                    # about 54 degrees; its mean about 42): the grade that sizes its skirt
KNOLL_FACE = 0.5                                    # the share of that skirt before the face (beside the frame): the opening's own face
KNOLL_WARP = 0.2                                    # how much the skirt's run lengthens by a noise round the outline (never a circle)


def knoll_skirt(full):
    """Units over which a knoll's crest `full` units over the floor falls to the floor at KNOLL_STEEP (a cosine's steepest is pi/2 its mean):
    the least run a natural grade needs (knoll_lift())."""
    return math.pi / 2.0 * float(full) / KNOLL_STEEP


def knoll_lift(u, v, top, crag, key, half):
    """The small natural hill a hillside way is set into on flat land (FEAT.305, option 2; MAPEDIT.574, the user on 12836 S: "There got to
    be a hill, at least small one"; on 118877 E: "still too massive"), over points `u` (units before the pocket's front, behind it negative)
    and `v` (across): (height over the floor, weight 1). Its crest is round about a middle KNOLL_MIDDLE behind the pocket's front, just wide
    enough to hold the pocket's walls (POCKET_DEPTH and one row behind, the frame's `half` and KNOLL_RIM either side, the flank rows at
    least) at `top` (the walls' height: the frame's own top under the land)
    and `crag` more, its middle KNOLL_CROWN higher; outside it the land falls along the ray from its middle by a cosine over knoll_skirt()
    (each direction lengthened by its own KNOLL_WARP noise: no circle, no straight side), before the face over KNOLL_FACE of that (the
    opening's own face), and on below the floor at KNOLL_STEEP (the land round it built up, never cut; a hollow beside is not filled
    wide). No stamp under it, no terrace face over
    it: the whole hill. Pure."""
    sa, sb = seed_of(key)
    wa = max(float(half) + KNOLL_RIM, POCKET_HALF + ALONG_STEP)        # the flank rows (regions(): a row beside the pocket) and the frame
    back = POCKET_DEPTH + ALONG_STEP                                  # the pocket and its back row, behind the front
    radius = math.hypot(wa, max(KNOLL_MIDDLE, back - KNOLL_MIDDLE)) + EDGE     # the round crest that holds them
    du = u + KNOLL_MIDDLE
    ray = np.hypot(du, v)
    r = ray / radius
    outside = np.maximum(ray - radius, 0.0)                            # units outside the crest along the ray from its middle
    full = float(top) + 2.0 * TOLERANCE
    angle = np.arctan2(v, du)
    warp = 1.0 + KNOLL_WARP * value_noise(np.cos(angle) * 1.7 + sa, np.sin(angle) * 1.7 + sb)
    run = knoll_skirt(full) * warp * np.where(u > 0.0, KNOLL_FACE, 1.0)
    t = np.clip(outside / run, 0.0, 1.0)
    crest = full + KNOLL_CROWN * np.clip(1.0 - r ** 2, 0.0, 1.0) + crag * value_noise(u / 3.0 + sb + 5.0, v / 3.0 + sa)
    height = np.where(r <= 1.0, crest, full * 0.5 * (1.0 + np.cos(np.pi * t)))
    height = np.where(t >= 1.0, -KNOLL_STEEP * np.maximum(outside - run, 0.0), height)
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
    u = dx * fx + dy * fy                 # units before the front, toward the open side (behind it: negative)
    v = dx * fy - dy * fx                 # units across
    av = np.abs(v)
    inside = (av < POCKET_HALF) & (u <= 0.0) & (u > -POCKET_DEPTH)
    threshold = (av < max(POCKET_HALF, half)) & (u > 0.0) & (u <= reach)
    # positive on the walls, the pocket's own bounds half open as `inside` (a point on its front line is in it, one on its side or back
    # line is wall: the front of a mouth often falls on a row of points)
    back = -u - POCKET_DEPTH + EDGE             # across it linear to its back line, from the threshold's row too (the cut's crossing at the plate)
    wall = np.where(av < POCKET_HALF, np.where(u > 0.0, back, np.maximum(av - POCKET_HALF + EDGE, back)),
                    np.minimum(EDGE - u, np.maximum(np.maximum(av - POCKET_HALF + EDGE, u), back)))
    near = (av <= POCKET_HALF + POCKET_RIM) & (u > -(POCKET_DEPTH + FACE_DEPTH))
    wall = np.where(near, wall, -1.0)     # the cuts: the pocket's walls and the face's front beside the opening, never the body's own outline
    floor = np.broadcast_to(np.asarray(floor, np.float64), land.shape)
    if knoll:       # a hillside way's small hill on flat land (knoll_lift())
        height, weight = knoll_lift(u, v, top, crag, key, half)
    elif mound:     # a bare opening: one mound, its slope limited (mound_lift())
        height, weight = mound_lift(u, v, top, crag, key, half)
    else:
        height, weight = body_lift(u, v, top, crag, key, earth, snug)
    body = land + (floor + height - land) * weight          # the body eases into the land round it (over a drop too, never a ledge)
    if most is not None:
        body = np.minimum(body, np.maximum(most, land))
    raised = (weight > 0.0) & (body > land + 0.05) & ~((av < max(POCKET_HALF, half)) & (u > 0.0))   # never before the frame (2783 W)
    level = np.where(raised, body, land)
    lo = floor if least is None else np.maximum(floor, np.minimum(land, least))
    level = np.where(inside | threshold, lo, level)
    free = np.ones(land.shape, bool) if keep is None else ~keep
    return np.where(free, level, land), wall, inside | threshold | (raised & free)


def rim_most(value, band=False, crawl=False):
    """(up, down): the most a mouth's footprint may stand over the land beside it (the opening's face: its top and the crag) and the land
    beside it over the footprint (the face the mouth is cut into: the stamp's own height and crag; a lip's, a bank's: an outcrop's) (E21
    rule 1: a mouth never makes a cliff of its own)."""
    top, _least = top_of(crawl)
    crag = CRAG.get(value, BAND_CRAG)                  # the value's own crag on a lip too (its rock); a bank's: a lip's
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
    flank = (a >= POCKET_HALF) & (a < POCKET_HALF + step) & (out >= seat) & (out < seat + max(POCKET_DEPTH, step))   # a row: the pocket's or its back's
    return thr, inside, back, flank


def flank_front(out, along, seat, half):
    """The points before a frame `half` units half wide at `seat` (as regions()' threshold, over the frame's width). Pure."""
    seat, at = (float(seat[0]), float(seat[1])) if isinstance(seat, (list, tuple)) else (float(seat), 0.0)
    return (np.abs(along - at) < half) & (out >= min(-MOUTH_IN, seat - MOUTH_IN)) & (out < seat)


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
    if inside.any() and float(np.abs(over[inside]).max()) > LIP + TOLERANCE:     # (none: the threshold's last row is its floor, up to the cut)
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


def window_of(plate, letter, box, inside=0.1):
    """(j0, j1, i0, i1): the fine points over the cell beyond the side, PAD units either side along it and 28 units out, `inside` cells
    into the room."""
    cx, cy = middle(plate)
    pw, ph = (plate.get("part") or [CELL, CELL])[:2]
    reach, wide = 28.0 / CELL, (PAD + (pw if letter in "ns" else ph) / 2.0) / CELL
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


def taken_beyond(m, plate, plates):
    """Whether the cell beyond the side of mouth `m` holds another room (a plate whose middle lies in it): the band depth mode (E12). A
    bridge's plate is no room on the land there (its deck stands over it): the cell stays free."""
    return beyond_of(m, plate, plates) is not None


def across_of(m):
    """The room across the mouth's own way (its edge key "a:dir|b:dir", the other end from `m["room"]`), "" for none."""
    return _across(str(m.get("key", "")), str(m["room"]))


@functools.lru_cache(maxsize=1 << 16)
def _across(key, room):
    """across_of() by its two strings (building_fronts.lay_all() asks it once a corridor a mouth: 7 million times a join, FEAT.517 R2 A)."""
    ends = [t.split(":")[0] for t in key.split("|")]
    rest = [e for e in ends if e and e != room]
    return rest[0] if rest else ""


_BEYOND = [None, None]      # (plates, {(floor(x), floor(y)): [(order, room id, x, y)]}) while lay_all() runs: beyond_of() by cell, not over every plate


def _beyond_index(plates):
    index = {}
    for order, (rid, other) in enumerate(plates.items()):
        if "c" not in other or other.get("kind") == "bridge":
            continue
        ox, oy = middle(other)
        index.setdefault((math.floor(ox), math.floor(oy)), []).append((order, str(rid), ox, oy))
    return index


def beyond_of(m, plate, plates):
    """The room whose rectangle's middle lies in the cell beyond the side of mouth `m` (taken_beyond()), None for none. By the rooms'
    rectangles (middle()), never the plates' points `c`: the planes stage moves a clipped plate's `c` up to 5/16 cell off its rectangle,
    and two rooms clipped at their shared side move apart (120965 at -125.3125, 120962 north of it at -123.6875: 0.625 cell from the
    cell sought, so the cell read free, the mouth took its full body and "a walk across" refused it: no pocket, FIX.531)."""
    cx, cy = middle(plate)
    pw, ph = (plate.get("part") or [CELL, CELL])[:2]
    sx, sy = {"e": (1, 0), "w": (-1, 0), "n": (0, 1), "s": (0, -1)}[m["side"]]
    half = (pw if m["side"] in "ew" else ph) / 2.0
    bx, by = cx + sx * (half + CELL / 2.0) / CELL, cy + sy * (half + CELL / 2.0) / CELL
    if _BEYOND[0] is plates:        # the same answer from the plates near the cell: the first in the plates' order that lies in it
        found = [(order, rid) for gx in {math.floor(bx - 0.5), math.floor(bx + 0.5)} for gy in {math.floor(by - 0.5), math.floor(by + 0.5)}
                 for order, rid, ox, oy in _BEYOND[1].get((gx, gy), ()) if rid != str(m["room"]) and abs(ox - bx) < 0.5 and abs(oy - by) < 0.5]
        return min(found)[1] if found else None
    for rid, other in plates.items():
        if str(rid) == str(m["room"]) or "c" not in other or other.get("kind") == "bridge":
            continue
        ox, oy = middle(other)
        if abs(ox - bx) < 0.5 and abs(oy - by) < 0.5:
            return str(rid)
    return None


def tilted(plate, letter):
    """Whether the room's plate tilts its side's middle more than LIP off its floor, under or over (E15, E20): the mouth's terrace and pocket are cut to the
    door's floor (door_floor(), the room's own level the game stands the piece at), never to the plate's lower edge (a pit before the door: 8762 E);
    there the terrace is a fill at the door's floor, its apron easing down to the plate. Counted (`mouth_tilted`), laid as any."""
    cx, cy = middle(plate)
    pw, ph = (plate.get("part") or [CELL, CELL])[:2]
    sx, sy = {"e": (1, 0), "w": (-1, 0), "n": (0, 1), "s": (0, -1)}[letter]
    mx, my = cx + sx * pw / 2.0 / CELL, cy + sy * ph / 2.0 / CELL
    return abs(float(floor_at(plate, letter, np.array(mx), np.array(my))) - door_floor(plate)) > LIP


def cut_bits(fields, new, keep):
    """The cut bits (as word_cliffs, cuts.bin: east bit 0, south bit 1, the crossing in bits 2-4 / 5-7) where one of `fields` (positive
    inside) changes sign between two points whose land differs by CUT_LEAST or more, not on `keep`; the first field wins an edge. (bits,
    edges)."""
    H, W = new.shape
    bits = np.zeros((H, W), np.uint8)
    edges = 0
    for k, field in enumerate(fields):     # the first (a pocket's walls) also against another's land that is its back wall: a face drawn, nothing moved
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
    bare first (bake/mouth_sunk.py; its row's `bare`), else as before (`unbare`: why)."""
    bare = mouth_sunk.first(lay_once, m, *args, **kw)
    if bare is not None and "seat" in bare[2]:
        return bare
    got = mouth_frames.laid_for_frame(lay_once, m, *args, **dict(kw, snug=True))
    wide = got if "seat" in got[2] else mouth_frames.laid_for_frame(lay_once, m, *args, **kw)
    got = (wide[:2] + (dict(wide[2], body="wide"),) + wide[3:]) if "seat" in wide[2] and wide is not got else got
    return got if bare is None else got[:2] + (dict(got[2], unbare=bare[2].get("unlaid") or bare[2].get("unseated", "")),) + got[3:]


def lay_once(m, plate, h, win, box, keep, stands, walks=None, band=False, parts=None, roof=None, canyon=None, foreign=None, framed=None,
             fitted=None, snug=False, bare=False):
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
    scale, cap = mouth_relief.capped_for(fitted, value, band)        # FIX.548: no raise over the frame chosen first's top and its crag
    lift, phi = shape(value, m["key"], out, along, run, top / BAND_HEIGHT if band else scale, ex=ex, ny=ny, letter=letter, band=band)
    lift = lift if cap is None else np.minimum(lift, cap)
    stand_any, least, most = cones(h.shape, stands, band_zone(out, along, run), base)
    target = np.minimum(np.maximum(hd, base + lift), np.maximum(most, hd))   # never over another room's cone
    target = np.where(out < -0.1 * CELL, hd, target)        # the stamp stops a tenth of a cell into the room (the window reaches further: E21)
    if band:
        target = np.where(hd - base >= min(RISE, top), hd, target)       # the neighbour's land already stands as the step: left as it is
    body = (lift > 1.0) & (np.abs(along) <= run / 2.0)
    walked = keep if walks is None else walks
    shore = plate.get("water") is not None and not m.get("shut")     # mouth_water's rule: a water room's mouth drawn however close the water
    if body.any() and float(walked[body].mean()) > WALK_SHARE and not band:      # a lip on the side line leaves a walk across it alone
        row["walk_share"] = round(float(walked[body].mean()), 2)
        if not shore:
            row["unlaid"] = UNLAID[m.get("shut") or "walk"]
            return None, None, row, None
        target, phi, row["unstamped"] = hd, np.full(hd.shape, -1.0), True        # nothing raised: cut into the land as it stands
    if bare and mouth_sunk.wet_near(plate, (parts or {}).get("water"), out, along, run):
        return None, None, dict(row, unlaid=mouth_sunk.WET), None
    hill = bool(m.get("hill"))
    target, phi = (hd, np.full(hd.shape, -1.0)) if bare or hill else (target, phi)     # bare, a hill: no stamp; its body is the rise (pocket())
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
    # the terrace before the face: the land from the room's edge to the face's foot set to the floor (a notch cut into a slope, filled
    # where low), the face behind it; at its back the pocket the inset fills, its front the seat. A lip's pocket opens on the side line
    # itself (its walls in the band). The own room's stand area holds nothing of its own mouth (E20): only the others' cones and land.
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
        held |= floor_points(plate, box, win)      # the room's floor point: no mouth moves it (contract() refloors to it; E22, 111644 N)
    drain = parts.get("water") if parts.get("water") is not None else np.zeros(hd.shape, bool)
    for s_ in stands:
        drain = drain | s_[0]                   # the rooms' stand areas and the water drain a hollow (bake/pits.py held_mask())
    sx, sy = {"e": (1, 0), "w": (-1, 0), "n": (0, 1), "s": (0, -1)}[letter]
    half = (plate.get("part") or [CELL, CELL])[0 if letter in "ew" else 1] / 2.0
    cx, cy = middle(plate)
    width = 2.0 * min(MOUTH_HALF, run * 0.45)
    framed = mouth_frames.planned_half(m, band) if framed is None else framed     # the frame's: the terrace before it level over it
    narrowest = max(TERRACE_LEAST, framed + TERRACE_MARGIN)
    if hill:        # FEAT.305: a hill's terrace is sized to its opening, its walls stand at its frame's own top (knoll_lift())
        width = min(width, 2.0 * narrowest)
        top = max(top, float(fitted["top"]) + mouth_frames.UNDER_LAND) if fitted and fitted.get("top") is not None else top
    if value in ROCK and not band:
        foot = rock_foot(out, along, hd - base, foot, top)     # rock already standing just behind the foot: the pocket is cut into it (7645 N)
    up_most, down_most = rim_most(value, band, crawl)
    lip = (lift > FOOTPRINT_LIFT) & (np.abs(along) <= run / 2.0 + BAND_END) if band else np.zeros(hd.shape, bool)   # as _laid() (less `held`)
    crag = BAND_CRAG if band else CRAG.get(value, BAND_CRAG)
    crag = crag if cap is None else max(0.0, min(crag, cap - top))        # the pocket's walls under the cap too
    first = chosen = None
    at_middle = None
    tore = dip = None
    # A hand's site set into the room (m["hand"], the portal's hand_front `inside`; MAPEDIT.606, the user's ladder: a cliff at the room is
    # the entrance's, no excuse): where every seat would tear the land, the last seats inside the room (hand_seats()). They keep E21 and
    # E12 as any seat (the release verify of 2026-11-16: 116709 S's rim stepped 6.6, 8211 E's 16.1 and moved 6 of another's points).
    lasts = hand_seats(m["hand"]) if m.get("hand") else []
    seats = seats_to_try(foot, run, water, m.get("along"))
    if shore:       # then every seat along the side up the water, the highest walls over the water first (mouth_water.bank_seats())
        seats += mouth_water.bank_seats(out, along, hd - base, run, seats, regions, POCKET_HALF, WATER_REACH,
                                        None if roof is None else np.isfinite(roof))
    moved = near = None
    for seat in seats + lasts:
        last = any(seat is h for h in lasts)
        if last and (not tore or near is not None):      # the ladder: a near-limit seat of the rules before a hand's
            continue
        names, step = blocked(out, along, seat, new - base, parts, water, step_least)
        if at_middle is None:
            at_middle = names
        if names:
            continue
        o, at = seat
        seat_xy = (cx + (sx * (half + o) + (at if letter in "ns" else 0.0)) / CELL,
                   cy + (sy * (half + o) + (at if letter in "ew" else 0.0)) / CELL)
        reach = max(o, 0.0) + MOUTH_IN
        t_new, psi = terrace(new, ex, ny, seat_xy, (-sx, -sy), base, width, reach, m["key"], held, least, most,
                             mouth_sunk.TOP + TOLERANCE if bare else FACE_LEAST, narrowest=narrowest)
        p_new, wall, area = pocket(t_new, ex, ny, seat_xy, (-sx, -sy), base, reach, held, least, most, mouth_sunk.TOP if bare else
                                   top if step is None else min(top, step), m["key"], mouth_sunk.CRAG if bare else crag, value == "hump", framed,
                                   (framed, BODY_DEPTH + (mouth_frames.fill_of(out, along, seat) or POCKET_DEPTH) - POCKET_DEPTH) if snug and not bare else None, bare,
                                   hill)
        wall = mouth_sunk.cuts(out, along, seat, wall) if bare else wall
        p_new = under_roof(p_new, roof, ~held)      # (after the cut: its walls' margin under a deck and the cap too)
        p_new = p_new if cap is None else np.minimum(p_new, np.maximum(hd, base + cap))     # nothing raised over the cap (FIX.548)
        p_new = off_line(p_new, hd, out, along, seat, ~held, POCKET_HALF + POCKET_RIM)     # its face on the side's cell line only at the opening
        ground = np.logical_or(*regions(out, along, seat)[:2])
        area = area | ((mouth_sunk.walls_of(out, along, seat) if bare else np.zeros(hd.shape, bool)) & ~held)     # the bare opening's walls its own land (held)
        p_new, filled, left = close_hollows(hd, p_new, ~held, drain | ground)     # E22: the body leaves no closed hollow (18463 W)
        area = area | filled
        if left > HOLLOW_LEFT:
            tore = tore or (round(left, 1), 0.0)
            continue
        # E21 rule 1: a mouth never makes a cliff of its own: its footprint's rim steps at most the face's height (rim_most()); a seat
        # that would tear the land is never laid there: the pocket slides on, or the mouth is `unlaid` ("would tear the land")
        mine = ((psi > -FACE_DEPTH) | area | lip) & ~held
        if foreign is not None and bool((np.asarray(foreign, bool) & (np.abs(p_new - hd) > 0.05)).any()):     # E12: never moves another's stand area or walk
            moved = True
            continue
        up, down = mouth_rim(p_new, mine, stood_of(mine, p_new, hd, base), **canyon_rim(canyon, door_floor(plate)))   # (a canyon's: its own)
        edge = np.zeros(mine.shape, bool)
        edge[[0, -1], :] = True
        edge[:, [0, -1]] = True
        if (mine & edge).any():         # at the window's edge the land beyond is unseen: what the mouth moved there is its step
            up = max(up, float(np.abs(p_new - hd)[mine & edge].max()))
        if up > up_most or down > down_most:
            tore = tore or (round(up, 1), round(down, 1))
            continue
        kept = stored(p_new).astype(np.float64)     # checked as the world stores it (half floats): as --verify reads it (mouth_faults())
        fault = mouth_sunk.fault(out, along, kept - base, seat, hd - base) if bare else \
            pocket_fault(out, along, kept - base, seat, step, water, crawl, None if roof is None else roofed(kept, roof, base),
                         own_deck(plate, roof, door_floor(plate)), framed)
        tried = (seat, step, p_new, psi, wall, area, fault, rim_margin(up, down, up_most, down_most))
        if fault is not None and fault.startswith(DIPS):       # E22: never seated on land a deck or a pass let below the floor (112509 S)
            dip = dip or fault
            continue
        if fault is None:       # graded (the user, 2026-11-16): the first seat well inside E21's range whose rock frame stands set in, else the first well inside, else the most inside
            rank = grade(tried[-1], out, along, kept - base, seat, fitted if value in ROCK else None)     # (grade(); a knoll's: as before)
            if rank >= SET_IN:
                chosen = tried
                break
            near = near if near is not None and near[0] >= rank else (rank, tried)
            continue
        if first is None:
            first = tried
    chosen = chosen or (near[1] if near else None)
    if chosen is None and first is None:
        row["unlaid"] = UNLAID[m["shut"]] if m.get("shut") else UNLAID["tear"] if tore else UNLAID["dip"] if dip else \
            UNLAID["moves"] if moved else next(UNLAID[k] for k in UNLAID if k in at_middle)
        if tore:
            row["rim"] = list(tore)
        return None, None, row, None
    seat, step, new_p, psi, wall, area, fault, margin = chosen or first
    row["rim_margin"] = round(float(margin), 3)
    thr = regions(out, along, seat)[0] & ~held
    if thr.any() and float((hd - base)[thr].max()) > LIP + TOLERANCE:
        row["tilted"] = True             # the threshold cut more than LIP into the own ground (E20): laid all the same
    if any(seat is h for h in lasts):
        row["hand"] = True
    if fault is None:
        row["seat"] = [round(float(seat[0]), 2), round(float(seat[1]), 2)] + ([step] if step is not None else [])
        row["face_top"] = mouth_frames.face_top(out, along, seat, new_p - base)
        row.update(framed=round(float(framed), 3), run=round(float(run), 2))   # levelled for: its frame no wider, nor its side (pick())
        row["fill"] = mouth_frames.fill_of(out, along, seat)       # its frame reaches the rock behind the pocket (MAPEDIT.887)
        row.update({"frame_first": fitted["model"]} if fitted and fitted["model"] else {"bare": True} if bare else {})
    else:
        row["unseated"] = fault
    footprint = ((psi > -FACE_DEPTH) | area) & ~held      # the mouth's own land: never another's walk, stand area or water (Held keeps it)
    # the cuts: the pocket's walls and its face's front for every value, then for rock the terrace's outline and the stamp's foot (a
    # knoll's terrace walls are earth)
    return _laid(row, new_p, hd, (wall,) + ((psi, phi) if value in ROCK else ()), held, footprint, band, lift, along, run)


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


FACE_REACH = 2.0 * FACE_DEPTH                       # units behind a bank pocket's back its face is looked for (bank_face())
UP_LOW = "the bank is no face over its sill: the rock at the water"   # a way up out of a river with nothing laid (up_bank_mouths())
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
    may be inside the room), and the pocket at its back (pocket()), its front the seat, as for a raising mouth. `keep`: water, walks and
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
    framed = mouth_frames.planned_half(dict(m, crawl=False))   # a bank's frame is never a crawl's (its row carries no `crawl`: 11152 S)
    new, psi = terrace(hd, ex, ny, seat_xy, (-sx, -sy), base, 2.0 * min(MOUTH_HALF, run * 0.9), BANK_BACK + MOUTH_IN, m["key"],
                       held, least, most, narrowest=max(TERRACE_LEAST, framed + TERRACE_MARGIN))
    new, wall, area = pocket(new, ex, ny, seat_xy, (-sx, -sy), base, BANK_BACK + MOUTH_IN, held, least, most, key=m["key"], crag=BAND_CRAG,
                             earth=True, half=framed)
    new = under_roof(new, roof, ~held)
    row["shore"] = round(shore, 2)
    mine = ((psi > -FACE_DEPTH) | area) & ~held
    up, down = mouth_rim(new, mine, stood_of(mine, new, hd, base), floor, **canyon_rim(canyon, floor))  # E21 rule 1
    up_most, down_most = rim_most(m["value"])
    if up > up_most or down > down_most:
        row["unlaid"] = UNLAID["tear"]
        row["rim"] = [round(up, 1), round(down, 1)]
        return None, None, row, None
    fault = pocket_fault(out, along, np.where(wet, 0.0, new - base), back, roof=None if roof is None else roofed(new, roof, base),
                         half=framed)
    if fault is None:
        row["seat"] = [round(float(back), 2), 0.0]
        row["face_top"] = mouth_frames.face_top(out, along, back, np.where(wet, 0.0, new - base))
        row["framed"] = round(float(framed), 3)
        row["fill"] = mouth_frames.fill_of(out, along, back)
    else:
        row["unseated"] = fault
    bits, edges = cut_bits((wall,), new, keep)
    moved = new - hd
    row.update({"cut_edges": edges, "raised_points": int((moved > 0.05).sum()), "raised_most": round(float(moved.max()), 2),
                "lowered_points": int((moved < -0.05).sum()), "lowered_most": round(float(-moved.min()), 2)})
    return new.astype(np.float32), bits, row, ((psi > -FACE_DEPTH) | area) & ~held


def lay_all(mouths, plates, fine, box, wet, cores, corridors, cuts=None, rock=None, roof=None, ways=None, mouth_doors=None, canyon=None, pieces=None):
    """Every mouth on the land `fine` (the whole fine grid, in place), and its cuts and rock paint when given: (rows, laid). A terrace once
    laid is kept from the mouths after it (two rooms a cell apart, each with a mouth into it: the second's rock never fills the first's
    notch). `wet`: the water mask; `cores`: [(room, (c0, c1, d0, d1))] the stand areas; `corridors`: corridors.bin's rows. A mouth whose cell
    beyond holds another room (taken_beyond()) is laid in the band depth mode (E12), a bank one too. Each laid row carries `footprint` (runs_of():
    the terrace, its face and a band lip, which the side bake holds under `mouth`) and `moved_others`: the points of another room's stand
    area or of a walk the mouth moved (E12's ratchet: 0). `roof`: deck_roof() of the whole grid (None: worked out from `plates`). `ways`:
    bool over the grid, the other portals' doors' thresholds (held at their floors before the mouths, bake/doors.py): kept as walks.
    `canyon`: int8 over the grid, the canyons' held parts (FEAT.227; canyon_rim()); a row's `canyon`: those beside its footprint ({part: runs})."""
    _BEYOND[:] = [plates, _beyond_index(plates)]
    try:
        return _lay_all(mouths, plates, fine, box, wet, cores, corridors, cuts, rock, roof, ways, mouth_doors, canyon, pieces)
    finally:
        _BEYOND[:] = [None, None]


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


def digest_of(m, plate, win, box, before, keep, stands, walks, band, parts, roof, part_, others, banked, shut, floor, wet, row):
    """The digest of all one mouth's laying reads (FEAT.517 R2 A, _lay_all()'s pieces): its record and plate, its window's land and masks,
    the stand areas about it, the frames' table (mouth_frames.table(), read by the frame's fit) and the switches of the laying."""
    from bake.join_pieces import digest
    return digest(m, plate, win, box, before, keep, [(mask, float(med), bool(own)) for mask, med, own in stands], walks, bool(band),
                  {k: parts[k] for k in sorted(parts)}, roof, part_, others, bool(banked), shut, float(floor), wet, row,
                  _frames_bytes(), bool(mouth_relief.HILLS_ON_FLAT))


@functools.lru_cache(maxsize=1)
def _frames_bytes():
    return open(mouth_frames.TABLE, "rb").read() if os.path.exists(mouth_frames.TABLE) else b""


def _lay_all(mouths, plates, fine, box, wet, cores, corridors, cuts, rock, roof, ways, mouth_doors, canyon, pieces=None):
    rows, laid = [], 0
    if roof is None:
        roof = deck_roof(plates, box, fine.shape)
    held = np.zeros(fine.shape, bool)
    boxes = corridor_boxes(corridors)
    for m in mouths:
        plate = plates.get(m["room"])
        row = {"key": m["key"], "room": m["room"], "side": m["side"], "value": m["value"]}
        if plate is None or "c" not in plate or "f" not in plate:
            rows.append(dict(row, **({"skipped": UP_LOW} if m.get("up") else {"unlaid": UNLAID["land"]})))
            continue
        shut = mouth_water.excluded(m, plate, plates, middle)
        if shut in (mouth_water.UNDER, mouth_water.FALLS):       # never seated: under the surface, the waterfall's own opening
            rows.append(dict(row, unlaid=UNLAID[shut]))
            continue
        m = dict(m, shut=shut) if shut else m       # under a bridge: as before this rule
        floor = mouth_floor(m, plate)
        if m.get("up") and shut:                    # a way up out of a river under a deck: the rock at the water
            rows.append(dict(row, skipped=UP_LOW))
            continue
        band = taken_beyond(m, plate, plates) and not m.get("up")    # (its pocket is cut in its own room's bank, never a lip on the line)
        banked = m["value"] == BANK and not band
        win = window_of(plate, m["side"], box, BANK_IN / CELL if banked else WINDOW_IN)
        j0, j1, i0, i1 = win
        if j0 < 0 or i0 < 0 or j1 > fine.shape[0] or i1 > fine.shape[1]:
            rows.append(dict(row, skipped="the window leaves the map"))
            continue
        w_ = wet[j0:j1, i0:i1]
        water = plate.get("water") is not None
        # beside water a shore strip is kept (a bank never raised); at a water room one point for every value (the face comes down to the
        # water, E20), and its pocket holds against the water itself only (the water is its threshold)
        shore = 0 if banked else SHORE_ROCK if water else SHORE_DRY   # a bank mouth's terrace is cut into the shore itself: only the water is kept
        strip = dist_points(w_, shore + 1) <= shore
        across = across_of(m)
        near = near_rows(corridors, boxes, win, box)
        own = [r for r in near if {str(r[0]), str(r[1])} == {str(m["room"]), across}]
        walks = corridor_lines([r for r in near if r not in own], win, box)
        if ways is not None:
            walks = walks | ways[j0:j1, i0:i1]
        for owner, (a0, a1, b0, b1), mask in mouth_doors or ():      # another mouth's own door: its threshold is a walk here (2034 S)
            if owner != (str(m["room"]), m["side"]) and a1 > j0 and a0 < j1 and b1 > i0 and b0 < i1:
                y0, y1, x0, x1 = max(a0, j0), min(a1, j1), max(b0, i0), min(b1, i1)
                walks = walks.copy()
                walks[y0 - j0:y1 - j0, x0 - i0:x1 - i0] |= mask[y0 - a0:y1 - a0, x0 - b0:x1 - b0]
        own_walk = corridor_lines(own, win, box) if own else np.zeros(w_.shape, bool)
        prior = held[j0:j1, i0:i1]
        keep = strip | walks | prior | own_walk      # the stamp leaves all of it; the pocket only what is another's (E20)
        parts = {"water": w_ if water else strip, "walk": walks, "mouth": prior.copy()}
        beyond = beyond_of(m, plate, plates)
        stands = []
        others = walks.copy()           # another room's stand area or a walk: never moved (E12)
        for oid, (c0, c1, d0, d1) in cores:
            if c1 > i0 and c0 < i1 and d1 > j0 and d0 < j1 and not (banked and oid == m["room"]):   # a bank is cut to its own room's floor
                mask = np.zeros(keep.shape, bool)
                mask[max(d0 - j0, 0):d1 - j0, max(c0 - i0, 0):c1 - i0] = True
                if str(oid) != str(m["room"]):
                    others |= mask
                if str(oid) == across and across != beyond:
                    continue            # the room across the mouth's own way is no stand area of the land here (an instance, E8/E20)
                stands.append((mask, float(np.median(fine[d0:d1, c0:c1])), str(oid) == str(m["room"])))
        before = fine[j0:j1, i0:i1].copy()
        part_ = None if canyon is None else canyon_sunk(canyon[j0:j1, i0:i1], fine[j0:j1, i0:i1], floor)
        dig = None if pieces is None else digest_of(m, plate, win, box, before, keep, stands, walks, band, parts, roof[j0:j1, i0:i1], part_, others,
                                                    banked, shut, floor, w_, row)
        got = None if pieces is None else pieces.get("%s:%s" % (m["room"], m["side"]), dig)
        if got is not None:
            new, bits, row, footprint, others, touched, m_after = got
            if touched is not None:
                fine[j0:j1, i0:i1] = touched
            m.update(m_after)
        else:
            m_before = dict(m)
            first = not banked and mouth_relief.hill_first(m, plate, before, win, box)
            hill = first and mouth_relief.HILLS_ON_FLAT
            if first and not hill:      # Fable 2026-12-02: a hillside way on land too low for a bare opening: the small closed rock
                new, bits, footprint, row = None, None, None, mouth_relief.unlaid_row(row)
            elif hill:      # FEAT.305: the knoll, nothing else tried (off: HILLS_ON_FLAT)
                new, bits, row, footprint = lay(dict(m, value="hump", hill=True), plate, fine[j0:j1, i0:i1], win, box, keep, stands, walks, False, parts,
                                                roof[j0:j1, i0:i1], part_, others)
                row["hill"] = True
            elif banked:
                new, bits, row, footprint = lay_bank(m, plate, fine[j0:j1, i0:i1], win, box, keep, stands, w_, roof[j0:j1, i0:i1], part_)
                if m.get("up") and "skipped" not in row and (new is None or "seat" not in row):
                    # all or nothing (FIX.871): a seated pocket in the bank, or the rock at the water; a torn pocket too lays nothing and is
                    # no unlaid way (lay_bank()'s tear exit returns no land but an `unlaid` row)
                    new, bits, footprint, row = None, None, None, dict(row, skipped=UP_LOOSE)
                    for k in ("unlaid", "unseated"):
                        row.pop(k, None)
            else:
                new, bits, row, footprint = lay(m, plate, fine[j0:j1, i0:i1], win, box, keep, stands, walks, band, parts, roof[j0:j1, i0:i1],
                                                part_, others)
            rise = mouth_relief.rise_of(new, before, door_floor(plate)) if new is not None else 0.0
            flat = not first and new is not None and "unlaid" not in row and m["value"] in RAISING and not shut and \
                mouth_relief.alone_at(m, plate, before, win, box, rise)
            if not first and mouth_relief.HILLS_ON_FLAT and m["value"] in RAISING and not shut and mouth_relief.hillside(m) \
                    and (flat or (band and row.get("unlaid") == UNLAID["tear"])):
                # MAPEDIT.574: the words say a hill: alone on flat land (a crawl opening's; the others were laid so first: hill_first()), or
                # where a lip on the side line would tear it (12836 S), a small rounded natural hill (a hump, no lip, its own E21 range) instead
                new, bits, row, footprint = lay(dict(m, value="hump", hill=True), plate, fine[j0:j1, i0:i1], win, box, keep, stands, walks, False, parts,
                                                roof[j0:j1, i0:i1], part_, others)
                row["hill"] = True
            elif flat:                              # FIX.548: what would be laid raises a mound alone on flat land: the small closed rock
                new, row = None, mouth_relief.unlaid_row(row)
            if pieces is not None:      # (the window as the laying left it where it wrote there, and what it added to the mouth's record)
                touched = None if np.array_equal(fine[j0:j1, i0:i1], before, equal_nan=True) else fine[j0:j1, i0:i1].copy()
                pieces.put("%s:%s" % (m["room"], m["side"]), dig,
                           (new, bits, row, footprint, others, touched, {k: v for k, v in m.items() if k not in m_before or v is not m_before[k]}))
        rows.append(row)
        if new is None or "skipped" in row or "unlaid" in row:
            continue
        row["moved_others"] = int((others & (np.abs(new.astype(np.float64) - before) > 0.05)).sum())
        fine[j0:j1, i0:i1] = new
        if footprint is not None:
            held[j0:j1, i0:i1] |= ring(footprint)     # and the points beside it: a later mouth never steps the land at its rim (E21)
            row["footprint"] = runs_of(footprint, j0, i0)
            raised = mouth_relief.raised_mask(new, before)
            if raised.any():
                row["raised"] = runs_of(raised, j0, i0)     # all the land it raised, past its footprint too (the census's round: FIX.548)
            stood = stood_of(footprint, new, before, floor)
            if stood.any():
                row["stood"] = runs_of(stood, j0, i0)       # the land that stood as the face: its steps are the land's (mouth_rim())
            beside = ring(footprint) & ~footprint & (part_ > 0 if part_ is not None else False)
            row["canyon"] = {str(k): runs_of(beside & (part_ == k), j0, i0) for k in (abrupt_face.BED, abrupt_face.WALL, abrupt_face.LIP) if (beside & (part_ == k)).any()}
        if bits is not None and cuts is not None and bits.any():
            sub = cuts[j0:j1, i0:i1]
            sub[bits > 0] = 0
            sub |= bits
            if m["value"] in ROCK and rock is not None:
                rock_texels(fine, rock, win)     # a knoll's or a bank's pocket is cut in earth: no rock paint
        laid += 1
    return rows, laid


def report_path():
    from bake import paths as store_paths
    return os.path.join(store_paths.reports("world-bake"), "mouth_land.json")


SEATS = "mouth_seats.json"                           # the land stage's own output: the seats, which the game reads (CaveMouth.seat_of())


def write_seats(world, rows, looks=None, sites=None):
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
    (bake/mouth_frames.py frames_of()), `frame_none_fits` those no model fits (the game's plain frame), `banks` mouth_water.up_banks() (FIX.636)."""
    names = vocab.names(4)
    seats = {"%s:%s" % (r["room"], names[r["side"]]): r["seat"] for r in rows if "seat" in r}
    unlaid = {"%s:%s" % (r["room"], names[r["side"]]): r["unlaid"] for r in rows if "unlaid" in r}
    tilt = sorted("%s:%s" % (r["room"], names[r["side"]]) for r in rows if r.get("tilted"))
    crawl = sorted("%s:%s" % (r["room"], names[r["side"]]) for r in rows if r.get("crawl") and "seat" in r)
    laid = {"%s:%s" % (r["room"], names[r["side"]]): " ".join("%d:%d-%d" % tuple(t) for t in r["footprint"]) for r in rows if r.get("footprint")}
    canyon = {"%s:%s" % (r["room"], names[r["side"]]): {k: " ".join("%d:%d-%d" % tuple(t) for t in v) for k, v in r["canyon"].items()}
              for r in rows if r.get("canyon") and r.get("footprint")}
    stood = {"%s:%s" % (r["room"], names[r["side"]]): " ".join("%d:%d-%d" % tuple(t) for t in r["stood"]) for r in rows
             if r.get("stood") and r.get("footprint")}
    raised = {"%s:%s" % (r["room"], names[r["side"]]): " ".join("%d:%d-%d" % tuple(t) for t in r["raised"]) for r in rows
              if r.get("raised") and r.get("footprint")}
    frames, none_fits = mouth_frames.frames_of(rows, looks or {})
    hill = sorted("%s:%s" % (r["room"], names[r["side"]]) for r in rows if r.get("hill") and r.get("footprint"))   # laid as a hump (MAPEDIT.574)
    world.dump(SEATS, {"tool": "bake/mouth_land.py", "seats": dict(sorted(seats.items())), "band": sorted("%s:%s" % (r["room"], names[r["side"]])
               for r in rows if r.get("band") and r.get("footprint")), "moved_others": sum(int(r.get("moved_others", 0)) for r in rows),
               "laid": dict(sorted(laid.items())), "canyon": dict(sorted(canyon.items())), "stood": dict(sorted(stood.items())), "raised": dict(sorted(raised.items())), "unlaid": dict(sorted(unlaid.items())), "tilted": tilt, "crawl": crawl,
               "frames": frames, "frame_none_fits": none_fits, "hill": hill, "banks": mouth_water.up_banks(sites)}, end="\n", indent="\t", ensure_ascii=False)
    return len(seats)


def laid_check(world, fine, plates, box, mouths):
    """The mouths' check (bake/verify.py mouth_faults()) on the land as just laid, written to mouth_seats.json `faults_laid` ({way key:
    why}): the contract --verify holds the final land to (no later pass breaks a laid mouth; Held), read as the world stores it (stored())."""
    from bake import verify
    doc = world.load(SEATS)
    _checked, faults = verify.mouth_faults(mouth_relief.as_laid(checked_mouths(mouths, doc), doc), plates, stored(fine), box, doc.get("seats", {}), None, set(doc.get("unlaid", {})),
                                           {m["key"] for m in mouths if m.get("crawl")}, doc.get("frames"))
    doc["faults_laid"] = dict(sorted(faults))
    world.dump(SEATS, doc, end="\n", indent="\t", ensure_ascii=False)
    return doc["faults_laid"]


def edges_of(world):
    """The edge table's edges in the world folder (edges.json.gz, a bake input), [] without it."""
    if not world.exists("edges.json.gz"):
        return []
    return gem_fronts.fitted(json.loads(gzip.decompress(world.read_bytes("edges.json.gz"))).get("edges", []), world.load("surface.json") if world.exists("surface.json") else None)


def apply(world, say=print, fine=None, wet=None, doors=None, canyon=None, pieces=None):
    """Every raising and bank mouth on the world folder's land, in place (a WorldFolder or its path). Returns the counts. The join
    (tools/planes_join.py) passes its land `fine` (float32, changed in place, not written: the join writes it) and its water `wet` (bool):
    the mouths are laid there once the rooms of water stand at their reaches' levels and the closed sides' banks and the beds are made (the
    floors they ship at: 12361 N's water rose 0.5 after a mouth laid before the join), and held from there on (Held). After laying, the
    mouths' own check (bake/verify.py mouth_faults()) is written to mouth_seats.json `faults_laid`: --verify's on the final land must equal it.
    `doors`: the portals' doors (bake/doors.py doors_of(), held before the mouths): the thresholds of all but the mouths' own are kept
    (7642 N's door beside 7645 N's mouth, the bake re-check). `canyon`: the join's abrupt_face.Guard (FEAT.227): the mouth owns the land
    behind its room (Fable E7/E12): the canyon's points in a laid footprint are let go, the rest are its own cliff (lay_all()). `pieces`:
    bake/join_pieces.Patches, each mouth's laying an object (_lay_all(), FEAT.517 R2 A)."""
    from bake import planes_faces as pf
    from bake.world_io import as_folder, read_raster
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
        fine = np.array(pf.sc.load_fine(world)).astype(np.float32)
    cspec, rspec = meta["surface"]["cuts"], meta["surface"]["rock"]
    cuts = read_raster(world, cspec).copy()
    rock = read_raster(world, rspec, np.uint8, 2).copy()
    plates = world.load(meta["surface"]["document"])["plates"]
    heights = world.load("heights.json")
    if wet is None:
        wet = pf.sc.water_surface(world, fine) > fine + 0.05
    wet = wet.copy()
    if world.exists("sea_mask.json"):
        sm = world.load("sea_mask.json")
        sea = read_raster(world, sm) > 0
        k = fine.shape[0] // sm["height"]
        wet |= np.repeat(np.repeat(sea, k, 0), k, 1)[:fine.shape[0], :fine.shape[1]]
    cores = [(str(k), tuple(int(v) for v in r["core"])) for k, r in heights["rooms"].items() if len(r.get("core") or ()) == 4]
    surface = pf.sc.surface_of(world)
    corridors = surface["corridor_rows"] if surface else []
    ways = mouth_doors = None
    if doors:
        from bake import doors as doors_
        own = {(m["room"], m["side"]) for m in mouths}
        others = [d for d in doors if (str(d["room"]), SIDES.get(d["side"], d["side"])) not in own]
        ways = doors_.whole_mask(fine.shape, box, others, heights["rooms"])
        mouth_doors = [((str(d["room"]), SIDES.get(d["side"], d["side"])), win, mask) for d, win, mask
                       in doors_.whole_masks(fine.shape, box, [d for d in doors if (str(d["room"]), SIDES.get(d["side"], d["side"])) in own],
                                             heights["rooms"])]
    else:
        mouth_doors = None
    rows, laid = lay_all(mouths, plates, fine, box, wet, cores, corridors, cuts, rock, ways=ways, mouth_doors=mouth_doors,
                         canyon=None if canyon is None else np.where(canyon.mask, canyon.part, 0).astype(np.int8), pieces=pieces)
    seated = write_seats(world, rows, looks, sites)
    if canyon is not None:
        canyon.release(laid_mask(world, fine.shape))         # the pocket wins over a canyon's wall inside its footprint
    building_fronts.apply(world, edges, rows, mouths, plates, fine, box, wet, cores, corridors, doors, heights, sites, say)  # the ways into buildings
    from bake import mouth_choice
    mouth_choice.write_drawn(world, edges, falls, say=say)      # what every way into a place draws: one word a way (fact wayin.drawn)
    framed = world.load(SEATS)
    say("mouth land: frames: %d models picked, frame: none fits %d" % (len(framed.get("frames", {})), len(framed.get("frame_none_fits", []))))
    laid_check(world, fine, plates, box, mouths)
    if not given:
        world.put_fine(fine, meta)
    world.put_raster(cspec["file"], cuts, 6)
    world.put_raster(rspec["file"], rock, 6)
    world.dump("world.json", meta, indent="\t", ensure_ascii=False)
    path = report_path()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        json.dump({"tool": "bake/mouth_land.py", "mouths": [{k: v for k, v in r.items() if k != "footprint"} for r in rows]}, handle, indent=1)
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
        "%d tilted, other rooms' points moved %d, skipped %s" % (len(mouths), laid, band, seated, unseated, tilt, moved, json.dumps(why, sort_keys=True)))
    return {"mouths": len(mouths), "laid": laid, "band": band, "seated": seated, "unseated": unseated, "tilted": tilt, "moved_others": moved,
            "skipped": why}


from bake.mouth_held import Held, laid_mask, laid_of, ring, runs_of, stored  # noqa: E402,F401  (re-exported: the laid land read back and held)
from bake.mouth_body import HOLLOW_LEFT, canyon_rim, canyon_sunk, close_hollows, floor_points, mouth_rim, rim_steps, stood_of  # noqa: E402,F401  (the body against the land round it)
from bake.mouth_deck import deck_roof, own_deck, roofed, under_roof  # noqa: E402,F401  (the mouths under a deck and on their own)
from bake.mouth_water import SHORE_BAND, shore_of  # noqa: E402,F401  (a bank mouth's shore)
from bake.mouth_choice import RIM_EASE, SET_IN, grade, hand_seats, rim_margin, seats_to_try  # noqa: E402,F401  (the seats tried and the choice)
from bake import mouth_sunk  # noqa: E402  (the bare ordinary mouth: lay())
from bake.mouth_grid import corridor_lines, off_line, rock_texels  # noqa: E402,F401  (the window's rasters)

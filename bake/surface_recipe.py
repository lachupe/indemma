"""The surface's recipe: the numbers per terrain class, the radii, widths, tiles and solver settings, the words read.

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations


from bake import lexicon, words  # noqa: E402
from bake.grid import STEP_MAX, UNIT  # noqa: E402,F401  (UNIT: world units between two fine points)

# --- the recipe (design surface.md section 3; the prototype's numbers) ----------------------------------------------------------
CLASS_OF = {"CITY": "city", "ROAD": "city", "INDOORS": "city", "FIELD": "field", "BRUSH": "field", "FOREST": "forest",
            "HILLS": "hills", "MOUNTAINS": "mountains", "WATER": "water", "SHALLOW": "water", "RAPIDS": "water",
            "UNDERWATER": "water", "CAVERN": "rock", "TUNNEL": "rock"}
R0 = {"city": 6.5, "field": 6.0, "forest": 5.0, "hills": 4.5, "mountains": 4.0, "water": 5.0, "rock": 3.0}
G = {"city": 0.15, "field": 0.25, "forest": 0.35, "hills": 0.45, "mountains": 0.8, "water": 0.2, "rock": 1.0}
G_WALK = {"city": 0.3, "field": 0.4, "forest": 0.5, "hills": 0.7, "mountains": 1.0, "water": 0.4, "rock": 1.0}
T_OF = {"city": 0.65, "field": 0.65, "forest": 0.5, "hills": 0.35, "mountains": 0.25, "water": 0.8, "rock": 0.25}
WIDTH = {"city": 4.0, "field": 2.5, "forest": 2.5, "hills": 2.5, "mountains": 3.0, "water": 3.0, "rock": 3.0}
R_MIN = 2.5
HALF = 8.0
ROCK_STAND = 4.0                # a rock or mountain room's stand area: the mobs' ring 1 and the props' slots round it (units)
MOB_RING = 3.0                  # RoomOccupants ring 1 (2.4) plus a body's half width (0.6)
# RoomLayout.EXITS + STAIRWELL, (east0, north0, east1, north1) from the room's centre
STAIR_RECT = {"up": (5.6 - 1.9, 4.5 - 2.5, 5.6 + 2.4, 4.5 + 3.5), "down": (-5.6 - 2.4, 4.5 - 2.5, -5.6 + 1.9, 4.5 + 3.5)}
TILT_MAX = 0.06                 # design 0.15: a plate stays within 0.5 of its floor at its rim (no tilt fin on a corridor's end)
EPS = 2e-3                      # weight pulling the residual to 0 (design 1e-4; the prototype's 2e-3: influence ~17 points)
PLATE_CLEAR = 1.0
BRIDGE_HALF = 3.5               # a bridge's plate is a strip as wide as its deck along it (RoomWays.DECK_WIDTH 7; 6.4 until FEAT.124, review 21)
BRIDGE_REACH = 7.5
G_CLIMB = 2.5
G_STAIR = 1.0                   # a stair laid on a walked way too steep for its walk (FEAT.287, a socket's way in: bake/socket_fit.py stairs()), 45 degrees
SQUEEZE_SHARE = 0.45
STEEP_CUT = STEP_MAX            # bake.json heights.step_max: a drop over this on an unwalked side is a cut
# A portal's way in (docs/tasks/archive/height-field/entrances.md): a cave's mouth is set INTO a face of the land (review 14, Zaugurz at 8604 east).
PORTAL_ROOM = 2.5               # units the outside room's plate leaves free inside a portal side, so that the face stands at the side, not at the plate's rim
FACE_ICONS = ("cave",)          # the models set into a face: the land across is raised to the face's top where it lies lower
FACE_TOP = 6.5                  # a cave mouth's face over the door's floor: PortalIcon's rock round the mouth (MOUTH_ROCK_TALLEST 6.0) and a cover over it
FACE_DEEP = 11.0                # units behind the side over which the face's top fades back into the land as it was
FACE_SAMPLE = 0.75              # the land across a portal's side: this quantile of B over the half of the footprint nearest the door
# The release tiles (ADR 0261): 8-cell cores with 4 cells of overlap (a 16-cell window: a one-room edit stops there), blended by
# smooth ramps read at wandered coordinates (surface_window.tile_weight(), the one owner): no straight blend line. The ramp's half width is
# OVERLAP - BLEND_WANDER points, so that a wandered ramp stays inside the overlap. The solve stops by its tolerance (CG_TOL); CG_ITERATIONS
# is a cap no tile should meet (a WARN names one that does).
TILE_CELLS = 8
OVERLAP_CELLS = 4
BLEND_WANDER = 6.0              # points: the blend's ramps are read at coordinates moved by up to this (one noise for the whole map)
BLEND_WAVE = 23.0               # points: the wander's wavelength (about 3 cells)
CG_ITERATIONS = 3000
CG_TOL = 1e-6
LAND_BLOCK_CELLS = 8            # the land leaves the tiles as blocks of 8 x 8 cells (surface_bake.put_land_blocks(), pieces `land_block`)
LAND_GRID = 1024.0              # ... on the 1/1024 grid (steps a unit). TODO(feat/pc-grid): bake/solver.py THRESHOLD / DEVIATION_MARGIN once it lands
SOR_SWEEPS = 30
SOR_OMEGA = 1.7
GORGE_DEPTH = 12.0
GORGE_HALF = 6.0
GORGE_REACH_CELLS = 2.5
SEED = 7

## What a bridge spans when no water lies beside it (FIX.271, "if there is a bridge, it has to be over something"): a gorge's words, a
## crevice's, or a dip, gap or depression (116820 On a Bridge: "A steep dip ... A wooden bridge spans the dip").
BRIDGE_CUT_WORDS = __import__("re").compile(lexicon.canyon_name().pattern + r"|\b(dips?|gaps?|depressions?)\b",
                                           __import__("re").I)     # (the canyon forms' words: data/vocab/landform_words.json, FEAT.227)
WATERY_WORDS = __import__("re").compile(r"\b(river|stream|brook|creek|water|rapids|torrent)\b", __import__("re").I)
ROCK_NAMES = __import__("re").compile(r"\b(ledge|crag|cliff|precipice|scarp|outcrop|shelf)\b", __import__("re").I)   # (shelf: 107789 On a Flat Shelf of Rock, "Nothing grows on the windswept rock")
# A built room whose words cut it from the mountain's own stone (FIX.627: Durin's Tower 38004, "Carved from the living rock of Zirakzigil",
# on the summit's seat between the falls either side): its floor is that rock, and the drop beside it the mountain's face, no column.
CARVED_ROCK = __import__("re").compile(r"\b(carved|cut|hewn|hewed|delved)\s+(?:directly\s+)?(?:from|out of|into)\s+(?:the\s+)?"
                                       r"(?:living\s+|solid\s+|bare\s+)?(rock|stone)\b", __import__("re").I)


SUMMIT_TOP = 3.0                # units of a hand summit's top held at its height


CUT_GRADE = 1.8                 # rise a unit a steep natural slope carries between two plates; a drop over that in the gap is a cut (or words say cliff)
BLADE_DROP = 6.0                # units: land standing this far over both sides within BLADE_WIDTH points is a blade: it goes down
BLADE_WIDTH = 2
CUT_OFF_LINE = 2.6              # units a cut keeps off its cell line where the plates leave room (one point and a bit)
SADDLE_T = 0.08                 # the tension between held plates in the rooms' blocks (root C: a thin plate, no cone on a small plate)
SADDLE_REACH = 10.0             # units off a plate's rim over which the tension eases to SADDLE_T
SADDLE_BLUR = 6                 # points: the floor field's reach (a box blur, twice)
SADDLE_W = 0.06                 # its weight: thirty times eps, far under a shoulder's or a corridor's
COVER_RISE = 0.15               # units of rise a unit off the nearest plate or corridor point, in the rooms' old blocks (the fin clamp)
COVER_RISE_COR = 0.06           # ... where the nearest is a corridor point: the land beside a walk rises from it more gently (height/surface3: 7721)
COVER_OVER_COR = 1.0            # ... and stands at most this over the corridor that holds it (the land beside a walk does not climb the hill over it)
MARSH_WORDS = words.MARSH

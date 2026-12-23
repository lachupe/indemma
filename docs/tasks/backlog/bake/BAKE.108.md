---
id: "BAKE.108"
kind: "bake"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["PERF.76"]
owner: "Bake workers"
stage: "in-progress"
branch: "perf/bake-108-tiles-laid-once-1222"
worktree: "mume3d-bake108"
assignment: {"session": "1708b84f-ec70-4bdd-97e1-36ae2ff2e0e8", "name": "Bake workers", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-bake108", "branch": "perf/bake-108-tiles-laid-once-1222", "started": "2026-12-22T12:15:26Z"}
implementers: ["1708b84f-ec70-4bdd-97e1-36ae2ff2e0e8", "Bake workers", "Bake workers (1708b84f)"]
review: {"reviewer": "fresh reviewer started by Bake session d869c508", "model": "Opus or Sonnet (report does not say which)", "day": "2026-12-23", "sha": "1fcabf728c", "verdict": "land", "check": ["test_planes_tile_keys.py", "test_tile_laying.py"], "remaining": "pieces touched by a one-room edit in a real bake not measured", "source": "/home/aza/mume/storage/bake-review-1221/checks/morning/REVIEW-GROUP.md", "topic": {}, "recorded_by": "d869c508-761f-535d-9205-e0d6efccbc04"}
---

# BAKE.108 — Planes and faces follow the 8-cell tile decision (ADR 0261): stage 2 redoes what the ledges touch, not 59 of 62 tiles
## Goal and scope

The user, 2026-12-09: "I thought we said we want to spit this into 8x8 room max or something".

ADR 0261 (the user, 2026-12-05) made the land tiles 8 cells with 4 of overlap; the surface solve and the paint step follow it
(2,263 paint tiles). The planes and faces stage has its own tiling: 62 tiles over the whole map, and a changed ledge course
dirties every tile within `bake/planes_keep.py` MARGIN_CELLS (32 cells). Release stage 2 (the ledges notched) therefore marked
59 of 62 tiles dirty for 41 ledge courses and replayed 3: the rule of `bake/tile_pieces.py` works as written and saves nothing.
The same coarse tiles keep the tile solve at 2.7 cores of 12.

Wanted: planes and faces solved in pieces small enough that a ledge course, a moved room or a hand edit dirties its
neighbourhood only ("we expect the blast radius of changes to be rational and small"), either under ADR 0261's tile size or with
the reason it cannot be recorded here (its features are long: water reaches, cliffs, banks). First step: read why the stage kept
its own tiling and what the 32-cell margin stands for.

Owned paths: `bake/planes_keep.py`, `bake/planes_faces.py`, `bake/tile_pieces.py`, `bake/touched.py`.

Fact and owner: none new; the planes stage stays the one owner of its records.

## Acceptance

- Stage 2 of a release bake solves only the planes pieces a ledge course touches; the count is reported in the step log.
- A one-room hand edit dirties a bounded number of planes pieces, stated in this ticket.
- The baked planes and faces are the same within the verify's tolerances before and after (one cold bake compared with `bake/tools/compare.py`).

## Validation

The Python tests of the touched modules; the proof on the files of a kept bake, byte for byte where nothing shall change; the reviewed branch rides in the next normal bake (ADR 0524); timings warn, never fail.

## Decisions and evidence

2026-12-11 (worker): why the stage kept its own tiling, and the 32 cells. The planes tiles (35 cells, 62 with a room) are the
solve's, older than any keep, and a chain: each tile is solved on the land the tiles before it left, unlike ADR 0261's surface tiles.
A tile reads 10 cells round its cells (MARGIN 3 + SUB_EXTRA 3 + 4 spare: `planes_faces.READ_CELLS`). The 32 of MARGIN_CELLS was
FEAT.163's tolerance-era footprint of a height edit's effect through the whole bake; with piece hashes the effect beyond the reach
reaches later tiles through the land, which the live land part checks exactly where each tile runs. No tile reads ledges.json: a
ledge course reaches the tiles only as the notch in their land. Measured on the shipped world (bake.tools.stage_twice ledges):
48 courses meet 26 of 62 tiles grown by 0 cells, 59 grown by 32; 52 of 12948 land blocks of 8 cells.
Bound (this branch): a one-room hand edit dirties the tiles whose cells grown by READ_CELLS (10) meet the room's core: at most 4 tiles
of 35 cells for a room under 16 cells across (tests/test_planes_pieces.py); a later tile is solved again only where the land it reads
moved ("land moved" in the step log). Stage 2: no tile is dirty by its records; the tiles under a notch's reach are solved as
"land moved". Not covered here: the room planes' global solve carries 1e-4 to far rooms (FEAT.163, FEAT.518), which dirties their tiles.
Tile size: 8-cell tiles are not held back by a feature but by the reach and the chain: a reach of 10 cells round an 8-cell tile is
3.1x its own area in window (35-cell tiles 1.4x), ~4x the cold stage's window area; a ledge's reach would wake ~600 small tiles,
the cold stage's whole area. Details and numbers: `<storage>/bake-model/switch/speed/PERF76.md`. The default size is the user's call.
2026-12-11, the user via the coordinator: "What is chain and how do you think you can remove it? 16 probably is ok size"; "THis still
may be a deijskstra style spreading algorithm, not just serial on by one"; "I didn't get why it has to be 9 colour order and not just one
colour, but ok". ADR 0322: tiles of 16 cells, a chain in a fixed colour order (3 x 3 colours for READ_CELLS 10), the whole map's parts
made once and inherited. Bound with 16-cell tiles: a one-room edit dirties the tiles within 10 cells of the room's core, at most 9 (4 for a
room away from a tile's edge band); a re-solved tile moves only tiles of later colours near it: none from the last colour, at most 107
from the first, against every later tile in reading order.

Evidence: the release bake of package huntbake, 2026-12-09 on the test machine (12 cores, 30 GB): step logs `<storage>/bake-logs/20261209-182545-world` (first run, 48 min) and `<storage>/bake-logs/20261209-192609-world` (the resume, inputs unchanged). Stage 2: "59 of 62 tiles dirty (ledge 59), 3 replayed from planes.land"; "tiles 109.0s x2.7". Belongs to the bake reshaping (FEAT.517). Related: PERF.77, PERF.79.

## Handoff / resume

Updated: 2026-12-11
Commit: none
Implemented: nothing
Validation: none
Next action: read why the planes stage kept its own tiling
Blockers / unverified: none

Slice 1 (2026-12-11, branch perf/76-planes-pieces): one stated read reach (`planes_faces.READ_CELLS`) for the chain, land_key() and
the keep's records; MARGIN_CELLS and the ledge record deleted; the finish line counts "land moved". Rule tests:
tests/test_planes_pieces.py (read back, one-room wake bound, pieced = whole after an edit, a too-small reach caught, the chain = the
loop). Byte-identical by construction; the replay of release stage 1 then stage 2 waits for the machine (pkg26, pkg27).

Slice 2 (2026-12-11, same branch, ADR 0322): TILE_CELLS 16; colours(), colour_of(), near() in tools/planes_faces_stage.py and tiles_of()
in the colours' order; surface_bake WHOLE_MAP / whole_map_of() / window_state() / install_window(): a window takes the whole map's parts
made once, the window pickle leaves them out; PieceKeep keys the filled land per tile (whole.land). Rule tests (tests/test_planes_pieces.py,
each seen failing by a mutation): no two tiles of one colour near, and k the least; the order is the places' alone; pieced = cold after a
one-room edit; the same land for jobs 1, 2, 4; a ripple stays within the later colours near it; a window holds the whole map's parts it
was given and its pickle none. A visible change (the land between rooms): the proof is the coordinator's cold bake and the user's look.

2026-12-17 audit: still open; slices 1-2 landed (9ef132e31e, ADR 0322) but no cold/warm bake comparison or stage-2 piece count is recorded in this ticket; bake-track.md lists it open.

## Refresh 2026-12-22

Measured in the release bake of 2026-12-21 16:53 (<storage>/bake-logs/20261221-165322-world, step5.log and step7.log): nine changed rooms made 14 of 196 planes tiles dirty, 182 were kept, in stage 1 and in stage 2. On three bakes with new code the same day stage 2 redid 0 of 196. So the "59 of 62" is gone and the count is in the log. Left: the cold comparison with compare.py, and the figure for one edited room.

## Independent review 2026-12-23 · 1fcabf728c · fresh reviewer started by Bake session d869c508

- reviewer: fresh reviewer started by Bake session d869c508
- model: Opus or Sonnet (report does not say which)
- day: 2026-12-23
- sha: 1fcabf728c
- verdict: land
- check: test_planes_tile_keys.py, test_tile_laying.py
- remaining: pieces touched by a one-room edit in a real bake not measured
- source: /home/aza/mume/storage/bake-review-1221/checks/morning/REVIEW-GROUP.md
- recorded_by: d869c508-761f-535d-9205-e0d6efccbc04

## Review notes 2026-12-23 (REVIEW-GROUP.md)

Independent review at 1fcabf728c: LAND, check test_planes_tile_keys.py, test_tile_laying.py (recorded). Missing: the pieces touched by a one-room edit in a real bake; the bound of 9 tiles stands in the ticket but was not measured. Source: checks/morning/REVIEW-GROUP.md.

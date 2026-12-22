---
id: "FEAT.163"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
legacy_id: "FEAT.163"
owner: "unassigned"
superseded_by: "BAKE.109"
closed: "2026-12-21"
---

# FEAT.163 — Incremental release bake: start at the earliest changed stage, re-solve only the touched tiles
## Goal and scope

The user, 2026-10-29: "could we only rebake the area that changed AND the input that changed? Or from that input on.
And then analyse, which things like never change and which (user edited positions) change often?" About 25 release
bakes ran 10-23..10-29 (3-4 a day), each 10-14 min for the whole world, though most touch a few areas.

Today: stages read, fit, solve, land, fine_field, write, planes; BAKE.2's manifest tags each input with the first stage
that reads it (nearly all "read"); snapshots and --from-stage exist; --surface-cache re-solves only changed tiles (the
quick path only); surface-resume keeps the pre-ledge surface by its inputs' hash. The release recipe uses none of it.

Input churn, commits in 30 days: data/world/readings/ 601, found.json 240 (the bake rewrites it, BAKE.16), bake.json 103
(BAKE.3: input only), readings.json 93, layout_hand.json 81, pandora 69/32, heights_hand 32, readings_places 22,
side_kinds 21, relief 20, land_hand 20, regions 16; massifs, features, readings_places_over 1 each. Readings should
become stable later (the user), leaving hand edits and map edits as the frequent, local changes.

Build (after BAKE.17, BAKE.3 and BAKE.16):
1. Re-tag every input with the stage that truly reads it first.
2. release.sh starts at the earliest stage whose inputs, code or knobs changed (manifest against the last release's).
3. An input change maps to the tiles/area it touches; the release re-solves those tiles (the --surface-cache path in a
   release) and re-runs later stages per tile where the stage allows it.
4. The Godot steps (settle, census, ledges) run only when their inputs' hashes changed.
5. Proof: an incremental bake equals a full bake byte for byte on sample edits (a hand move in Bree, a reading, a
   regions change), as a test; the full bake stays one flag away.

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

- 2026-10-30, the user: "Yes, queue it next" (next in the BAKE queue). Order: BAKE.17 (one freshness answer) ->
  steps 1-2 -> BAKE.16 step 1 (found migration) -> step 3 -> step 4.
- 2026-10-30, the user asked which rules affect the whole map and whether that can be calculated. Global by nature,
  untouched by a room edit: the warp (named places, rivers, roads, coast), the Arda read, the recipe. Global by the way
  they are solved: the room-heights solve and the story (statements chain along exits), room_planes, the planes tiles'
  chain (each tile held at the land of the tiles before it), and water (a level carries a change downstream or across a
  lake). Step 3 starts with an influence study: for sample edits (a room raised in Bree, a hill room, a lakeside room)
  solve the edit's difference per stage and map where it exceeds a tolerance (e.g. 1 cm), plus any water reach it
  touches; that footprint is the set of tiles to re-solve, identical bytes outside it, a tolerance inside it.
- 2026-10-30, the influence study (step 3's measurement; `bake/influence.py A B --room=ID`, `tests/test_bake_influence.py`).
  Method: trial release of origin/main (base, 625 s), then the same bake with one `at` statement (room raised 0.5 units in
  `data/overlays/heights_hand.json`, never committed): (a) Bree, room 117097 (the one Bree room on the grid; the town's rooms are
  miniatures), (b) hill room 5242 (Broken Hills, open, no water near), (c) lake shore room 8803 (Northern Anduin Vale, floor 7.6, the
  lake's level 5.9). A hand statement is first opened in `read`, so every edit planned `full`: 4 trial bakes in 554-625 s each, plus a
  fifth, the same inputs again (null): equal to base in every file (compare.py: 26 of 27, the 27th is manifest's heights.json hash,
  which holds a clock), so the bake is deterministic and every difference below is the edit's. Distances are in map cells (a room =
  1 cell, height_fine 8 points a cell) from the edited room's centre; units are the bake's world units; float16 rasters step 0.0156 at
  32 units and up, so a single changed point at the top of the map is one step, not a size.
  Largest |difference| per ring (cells), height_fine / room floors (heights.json) / the rest:

  | edit | raster | 0-1 | 1-2 | 2-4 | 4-8 | 8-16 | 16-32 | >32 |
  |---|---|---|---|---|---|---|---|---|
  | Bree 117097 | height_fine | .668 | .141 | .027 | .0078 | .0078 | .0039 | .0156 (2 pts) |
  | | room floors | .502 | .082 | .035 | .0019 | 0 | 0 | .0001 (5 rooms of 19336) |
  | | height (coarse) | .512 | .098 | .012 | .0039 | 0 | 0 | 0 |
  | Hill 5242 | height_fine | .723 | .311 | .141 | .0098 | .0039 | 0 | .0156 (7 pts) |
  | | room floors | .499 | .307 | .061 | .0069 | 0 | 0 | .0001 (5 rooms) |
  | | height (coarse) | .547 | .268 | .063 | .0039 | 0 | 0 | .0039 (1 pt) |
  | Lake 8803 | height_fine | .801 | .430 | .051 | .0195 | .0078 | .0078 | .0312 (14 pts) |
  | | room floors | .504 | .119 | .040 | .0084 | .0001 | 0 | .0001 (17 rooms) |
  | | height (coarse) | .477 | .078 | .039 | .0195 | .0078 | .0078 | 0 |

  Reach (largest distance, cells), the footprint (99% of the points at the tolerance) and the strays (points past 32 cells):

  | edit | room floors >=1 cm / >=1 mm | height_fine >=1 cm / >=1 mm, 99% within | strays past 32 (>=1 mm) | height >=1 mm |
  |---|---|---|---|---|
  | Bree | 2.0 / 4.0 | 2.8 / 20.0 | 2 (1 at 209 cells, one ulp) | 5.4 |
  | Hill | 3.0 / 5.1 | 3.8 / 7.6 | 7 | 76 (1 pt) |
  | Lake | 3.7 / 6.1 | 4.3 / 25.4 | 14 | 16 |

  Other rasters (all three edits): classes, ground, faces, paint_classes: 0 points differ. water.bin/water.json (the water level
  raster): 0 points differ, even at the lake (the lake's level did not move: the raised shore room is above it). rock: 12-25 points,
  within 1-4 cells (17 cells at the lake, 1 point, 1 step). paint (plate share, path wear): within 1.2 cells (Bree, hill); at the
  lake paint and paint_ways (the wet-ground channel) differ over 16 cells (963 and 826 points, up to 255: the shore's wet ground is
  redrawn). corridors.bin differs in all three (the walked corridors take the floors). cuts.bin: lake 1 point at 3.8 cells; Bree and
  hill the same 17 crossing bytes at (381-385, -171), 135-195 cells away (see below).
- What reaches far, and why. (1) The room-heights solve and story are map-wide: 5 to 17 rooms more than 32 cells away moved by
  0.0001, one step of heights.json's four decimals, 100 times under a millimetre. It is the solver's carry, not a rule. (2) Those
  sub-millimetre carries are what height_fine's strays are: a point whose float16 rounding tips, 1 step (0.002-0.03, as big as the
  value's step), one to 14 points a bake, scattered over the map (e.g. (366,-222), (348,-78), (450,-66)), none with a neighbour
  changed. Not a footprint: the hill edit's strays also stand at Bree. (3) cuts.bin: 17 crossing bytes (a cut line's crossing
  position along an edge) at (381-385, -171), the same bytes for Bree and hill, none for the lake; planes_faces.json counts
  cut_edges.rock 12029 -> 12031 in both. The cut crossings are `massifs.py cut_fractions()` on the final land, so they move
  when a far point's step tips (the cause is inferred, not proven: the stage outputs were not dumped between stages to keep to one
  bake an edit). (4) No water reach moved: the water is local to an edit unless a level carries (an edit of a reach's room that
  moves its level was not sampled).
  Which stages carry what: the solve/story carry the 1e-4 everywhere (room floors); the surface and the planes tiles carry the
  footprint (floors to 4-6 cells at 1 mm, height_fine/height to 8-25 cells at 1 mm, rock, corridors, paint); the water stage carries
  nothing here except the shore's wet-ground paint at the lake.
- Proposal for step 3. Tolerance: X = 1 mm on a floor and 1 float16 step on a height point; outside the footprint the incremental
  result may differ from a full bake by at most that, and identical bytes are not promised (the sampled edits changed up to 17 rooms
  by 1e-4 and up to 14 height points by one step beyond 32 cells). Tile set: every tile within 32 cells of an edited room (the 1 mm
  footprint is 25 cells at most, 5 to 6 for floors; 32 gives margin) plus every tile a water reach of a touched room covers (whole
  reaches: a level carries downstream or across a lake; to verify with an edit that moves a level) plus the rooms that a statement
  touches (a statement's closure: the exits it chains along). Global by nature and re-run each release: the warp, the Arda read and the
  recipe; global by solve and kept global: room-heights solve plus story (about a minute; the tiles would get the 1e-4 from it),
  room_planes (15 s); massifs' cut crossings (a few bytes, accept as stray or re-run `cut_fractions()` globally). Check for step 3's
  proof: incremental vs full, floors <= 0.001 outside the tile set, height_fine <= 1 step per point and no 3 changed points adjacent
  outside it, water.bin equal, classes/faces/ground equal. Open: an edit that is not a floor (a massif, a river course, a readings
  fact) was not sampled; the three here are hand heights.
- FEAT.165 (editor preview of a pending height statement) is the user's other half of the question, parked.
- 2026-10-31, step 3 built for hand height edits (branch feat/feat163-tiles): surface tiles kept and read back (slice 2), planes tiles'
  outcomes kept and replayed in tile order (slice 3; the feared blocker was not one: an outcome's reaches and steps are numbered by the
  commit, `base + n`, so a replay on a world with more or fewer reaches before it numbers them as that world wants). The touched rooms
  are found against the previous surface's own room floors (`tiles/rooms.json`), never heights.json's final floors (the planes stage
  moves nearly every floor). Proof, incremental vs the study's full bakes (the new base equals the study's base in all 26 world files):
  Bree / hill / lake: height_fine 1 / 6 / 12 points differ, each one float16 step (0.0156), all isolated (no two adjacent), all past 32
  cells (the study's strays); height (coarse) 0 / 1 / 0 point (0.0039); floors 5 / 5 / 17 rooms by 0.0001 (none over 1 mm); classes,
  ground, faces, cuts, rock, paint*, water.bin, water.json, massifs, steps, ledges: identical. Tiles solved: surface 29 / 15 / 30 of 270,
  planes 6 / 5 / 9 of 65 in each stage. Timings on a shared desktop (another session's tests ran alongside, load up to 14): release
  542 s full (base) against 499 / 600 / 699 s incremental, the study's full bakes 554-625 s; the parts that shrank: the planes tiles
  49 s -> 16-22 s in each stage, the surface solve 70 s -> 58-69 s. What stays: the global passes of the planes stage (room planes,
  word cliffs, join, about 60 s a stage), the story passes and solve (stage 1 is `full` from read), stage 2's 150 s.

## Handoff / resume

Updated: 2026-10-30 (CET), branch feat/bake17-freshness (BAKE.17 with steps 1-2)
Implemented: steps 1-2. Every input carries the stage that first opens it (an audited release trial: an `open` hook reading the stage
off the stack); `bake/stale.py` is the one freshness answer; `release.sh` keeps a release into data/world
(`<storage>/release-keep/`, the newest two) and the next one starts each stage where its inputs, code or knobs changed (`stale.py plan`,
`--full` bakes all). docs/current/bake-pipeline.md "The incremental release".
Validation: trial releases on arch: a massifs.json edit (style sheer -> stepped, a planes input) baked incrementally (stage 1 from
planes, the ledges planned again, stage 2 from fine_field because the ledges moved) = the full release with the same edit, 26 of 26
world files the same (manifest.json differed only by the run folder knob, no longer recorded). 503 s against 893-979 s full. An edit to
regions.json (first opened in fine_field, counted from read: the story passes) plans `full` for both stages.
Next action: step 3 (tiles), see "Notes for step 3".
Blockers / unverified: step 4 (the Godot steps by their inputs' hashes) is not needed: they run again every release (about 30 s) and
are held by content (deterministic: the same bytes twice).

### Notes for step 3 (the tiles)

- The story passes are the wall: they bake read..fine_field twice and hand the bake floor shifts from `read` on, and a snapshot keeps
  the shifts, so any input first opened in read..fine_field (regions, the hand layers, the knowledge layer, the readings' facts)
  counts from `read` (stale.count_from()). Keying the shifts by their own inputs (or diffing them: a local edit should move only its
  area's shifts) is what lets a hand move in Bree start later than `read`.
- Only the planes stage's inputs start late today (massifs, features, readings_places/over/skies, the readings and every overlay's
  hand sides for the side kinds, barrier words, sides_hand, readings_place), plus the census (write). They are the frequent-but-rare
  ones; the frequent ones (readings 601, found 240, layout_hand 81) are read-stage inputs.
- Code: world_bake.py imports every stage's modules at the top, so any bake code but the planes-only modules counts from `read`
  (manifest.CODE_STOP splits the planes stage off). Per-stage code keys need the stages' modules imported in their stage.
- A massif edit moved the ledges, so stage 2 ran from fine_field (248 s): an input of stage 1's planes stage reaches the ledges; an
  input read only by stage 2's planes could skip more. The surface resume kept the surface (no re-solve) in both stages.
- The tiles: surface_tile.py keys a quick tile by what it reads; planes tiles hand each other the world in memory (B7), so a per-tile
  rerun needs the joins redone first. An input-to-area map (an overlay entry's rooms -> cells) is the missing piece.
- Disk: a kept release is about 6 GB (two snapshot runs, stage 1's land, the surface resume).

## Superseded 2026-12-21 by PERF.79

The piece store replaced this mechanism (ADR 0328, 0346, 0362). Audit 2026-12-21, reviewed by Fable.

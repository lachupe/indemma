---
id: "FEAT.55"
kind: "feature"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "FEAT.55"
owner: "unassigned"
closed: "2026-10-25"
---

# FEAT.55 — Render audit: one owner for height, placement checked, a map doctor (why the broken spots persist)
## Goal and scope

The user, 2026-10-16, after a day walking the Misty Mountains block and reporting broken spots one at a time: "this
rendering issues thing seems like unsolvable. Can you do an audit of WHY all of this things happen? Can we just get rid
of them at the very code of the rendering and baking and preparing and whatever? ... When i complain, you fix single
entries, but the problems persist."

This record is a DESIGN and AUDIT only. Nothing is built, no map data is touched, nothing is baked. It covers four
things:
- the causes found in the code, grouped;
- the invariants the drawn world must always satisfy, measured map-wide and headless;
- the class-removing fix for each cause, done ahead of runtime as the user's rule asks;
- a plan in landable steps.

The evidence is the day's complaints (MAPEDIT.35/36/45 rounds 1-5, FEAT.52, FIX.225/231/232). All file:line references
are on origin/main f75ce91ea, read by three code readers and spot-checked by the coordinator. Stale panels and
duplicate panels are out of scope.

### The root: height has no one owner

The bake writes height. The layout edits it. The client mesh solves it again. Each one corrects itself toward the
others:
- `tilted_plates` imitates `MapElevation.controls()` (tools/world_bake.py:1708-1712);
- the floor reads the bake's cell mean, and the drawn land is then stamped from the floors (`SettledLand.drawn()`);
- found.json is searched on the land and then frozen.

The 2026-10-03 decision (docs/ground-unification.md) wrote "three truths" down as policy and reconciled them by
stamping rather than deriving them all from one source. Its lint (tests/architecture_smoke.gd `place_read`) is
enforced, but its allowlist still holds **83 reads in 19 files** of `floor_of`/`land_at`. The class lives on inside that
allowlist. This is why per-room fixes do not hold: each fix moves one room's numbers in one of the owners, and the
next bake or the next consumer disagrees again.

The two grids also do not line up. The bake's texels sit at the quarter points of a cell (2 per cell,
data/world/bake.json:205). The client's nine controls sit at the cell centre, the side midpoints and the corners. The
two can agree on means only, never at an edge.

Three roots, nine causes:

- **R1 Height has no owner:** C1, C2, C3, C5.
- **R2 Placement is taken as stated and never checked:** C4, C6, C7.
- **R3 Builders work room by room, blind to shared constraints:** C8, C9.

## Causes

**C1. Every consumer computes height on its own (R1).** Symptoms: the eye under the land (8489); ways standing proud
(213) or buried (142); "flying houses"; slab miniatures; sheets over voids; bridge and bank mismatch; land flowing into
miniatures (MAPEDIT.27).
- **The floor.**
  - `floor_of = surface_of + elevation_of` (src/shared/map/map_layout.gd:808).
  - The surface is `WorldSurface.height_at`, the mean of the cell's BAKED texels (src/shared/map/world_surface.gd:232-235).
  - `settle_surface()` sets it once (map_layout.gd:814-822), then flattens built groups and applies dips and lifts
    (:826-950).
- **The floor mesh.**
  - `MapTerrain.relief_arrays` (src/runtime/rooms/map_terrain.gd:1570) is built from `MapElevation.controls`
    (src/world/map_elevation.gd:543), which uses the room's own floor and side and corner heights against 3x3 cell
    MEANS.
  - It is eased to `land_edge` (map_layout.gd:795), which reads the DRAWN image (settled_land.gd:185). That is a
    different source from the one the floor reads.
- **The land.** The shader is bilinear on the drawn texels plus noise (src/runtime/world/shaders/world_terrain.gdshader:255,
  :366; the CPU copy is src/runtime/ground/land_height.gd:84).
- **Consumers with heights of their own.**
  - **Ways** stand at the anchor `RoomLayout.point` (map_room_view.gd:1024, rooms/room_ways_builder.gd:76). FIX.231's
    `sunk()` (:247-261) covers only openings going down. Ways up, climbs, slopes, trees, borders and hand heights are
    still on the anchor (FIX.232).
  - **Exit-line ends** sit on the floor plane, at y=0 for vertical ways (exit_lines.gd:393-428). This is a frame
    convention bug, not a height one.
  - **Lids** are set at `floor_of(anchor)` through `RectIndex.cell_origin` (map_window.gd:3638, rect_index.gd:291) and
    lifted only by walls (map_roof.gd:559-610, cap `MAX_BASE` 6.5). Miniature lids do the same
    (local_space_root.gd:891-935). Over a slope the flat lid floats.
  - **Footprint ground** is placed by `GROUND_DROP` (local_space_root.gd:941).
  - **`stand_y`** falls back to the anchor height (src/runtime/rooms/ground_field.gd:132; src/runtime/app/walker.gd:727).
- **Three height solvers.**
  - relief_read.py, with limits per exit (`Graph.limit` ~:806; `ledge_max` 13.8 at :48);
  - the world_bake.py area solve (Gauss-Seidel :1203-1217);
  - the client's MapElevation (raised rooms and plinths; src/map/layout_land.gd:1132).
- **Water** is in effect a fourth height: `settle_water` in both tools, `RIVER_DIP` and `BANK_SHARE`
  (map_layout.gd:251-260).

**C2. One land per cell (R1).** Symptoms: the trail halves at lake level (8258-8260); the ledge at water level (8207);
climb halves that cannot step.
- **Client.** `settle_surface` reads `_land(cell_of)`, with the cell from `RectIndex.centre_cell` (rect_index.gd:100).
  No floor is sampled per rectangle.
- **Bake.** `laid()` averages every room of a texel (world_bake.py:5047, 5126-5132), and the list of rooms is lost
  after that. `tilted_plates` skips cells with more than one room (:1743).

**C3. Steps fall on cell lines (R1).** Symptoms: slopes drawn as rock faces; peaks drawn as blocks; tilted tops (At the
Top 116257); the long ladder on a sheer face (8264-116257).
- **Bake.**
  - Every texel of a room is held flat (relief_land, world_bake.py:2542/2605) at 2 texels a cell, so the whole step
    lies in the 8 units across the cell line (comment at :1710-1714).
  - FEAT.52 B's `tilted_plates` (:1723-1790) runs only in misty-block. It is one-sided and keeps the cell mean, so a top
    tilts.
  - The limits are soft: over-limit steps are only reported (:4248-4256; relief_read's `explained` classes
    :1862-1873).
- **Client.**
  - Faces are drawn on cell lines from `across()` (map_elevation.gd:353-399): a slab up to 2.56, then a crag, then a
    cliff (map_room_view.gd:1068, 2000, 2315).
  - Raised rooms become plinth blocks (src/runtime/rooms/room_plinths.gd:43).

**C4. Storeys in the open world (R2).** Symptoms: 8237-8239 vanish from below and "the triangle"; 8207 blanking the
world.
- **The window.** It draws the body's storey and those below only (map_window.gd:2849; storeys above only in a
  `below_shown` space). The land is hidden below level 0 (world_terrain.gd:466; mask :491-518).
- **Unchecked storeys.** Hand, Pandora and `place_detached` set an open-world room's z with no check:
  - room_positions.gd:158-215;
  - tools/pandora_place.py, `storey = floor((z - z_ref)/2)`.
- **Land ignores z.** `land_at` drops z, so a room a storey up stands on the ground cell's land plus 4.6.

**C5. The land is cut by a mask under detail rooms (R1, and a cache class).** Symptoms: the holes east of Steep Trail
123123; the Zaugurz Outpost's front edge seen from 8657.
- **The cut.** `mark_rect` (world_terrain.gd:615) and ground_textures.gd:269-311 cut the land under every room drawn
  in detail.
- **The stale key.** The mask key (:497) misses moved rectangles.
- **The result.** A masked room whose floor is missing, shifted or not built leaves a void.
- **Footprints.** A footprint's ground is tied to the land only loosely.

**C6. Positions are taken as stated (R2).** Symptoms: long arrows; 9216/9217 apart; maze ways with no paths; torn rows
(8333/8334).
- The layers override field by field in order (src/shared/map/map_overlay.gd:89-100).
- Hand and Pandora positions are applied with no contiguity check (room_positions.gd:158-180).
- The only join pass, `place_detached` (:217-316), skips kept rooms and never joins large components (FEAT.51 is filed).

**C7. Answers frozen out of order (R2).** found.json step 6 searches both fits and seats on the shipped land, then
freezes them (tools/found_gd/steps/found_tool.gd:322-340; stamp tools/found_gd/layout/found_layer.gd:871).
- The layout reads the bake, and the bake reads the layout, so the result depends on the order the steps are run in.
- Each bake therefore needs a re-seat by hand.
- The brief said "fits are still land-blind". The code searches both fits and seats on the land; the fault is that the
  answers go stale, not that they are blind.

**C8. Spaces have one anchor and one way (R3).** Symptoms: Zaugurz's second way in has no mouth; caves entered only
vertically have no opening.
- A `PortalIcon` is drawn only for the record's own way (local_space_root.gd:119-155), and `space_head` suppresses only
  that way (room_ways_builder.gd:348).
- Cap openings come only from the boundary's `mouth` or from doors (tools/found_gd/rooms/map_presentation.gd:316, 381, 446).

**C9. Nothing checks the eye (R3).** Symptoms: A Small Crossing 8483 and A Narrow Trail 8484 (slabs, an arch over the
eye); floating rocks.
- The eye is the figure plus the eye height (first_person_view.gd:117-119). The camera's rock keep-out is off in first
  person (src/runtime/app/camera_controller.gd:36, 64).
- `stand_y` ignores rock (ground_field.gd:132).
- The rock builders never know where the eye is: `RockMass` with `EDGE` 4.45, `build_cliff`, plinths.

## Invariants

The map doctor checks these at two tiers.
- **Bake tier.** Python over the raster and the room records; seconds; run at every bake.
- **Client tier.** Headless Godot, reusing tests/ground_audit_smoke.gd and terrain_faults_probe, which are already a
  doctor. A full run with `--all` takes 35-50 minutes; the default run stays near the FIX rooms.
  - Builders emit their geometry as data (rock and plinth AABBs, way end points, lid planes), so the checks need no
    nodes.
  - Each commit runs the complaint rooms plus a fixed sample. The full map runs nightly.

| id | invariant | tier | threshold |
|---|---|---|---|
| I1 | A walkable room's floor is the drawn ground under it | bake (assert) and client | \|floor_of - mesh at every stand point\| <= 0.05; \|mesh edge - land\| <= 0.1 |
| I2 | The eye is clear of rock | client | no rock, face, plinth or lid in a cylinder r 1.5, up to eye + 0.5, at every stand point and along centre -> open-side midpoints |
| I3 | No point under the open sky lacks ground | client | built rectangles plus one cell: ground everywhere; no floor sheet more than 0.3 over the land except decks and stacked rooms; rebuilt after a move (cache) |
| I4 | Every way's drawn ends lie on its rooms' drawn ground (all kinds; bridge deck ends included, merged from I10) | client | <= 0.3 |
| I5 | No open-world room is off storey 0 unless a room is stacked over or under its rectangle, or its words justify it (bridge underpass, loft) | bake | 0 |
| I9 | Land slopes: no jump between neighbouring texels above k unless the side is worded a cliff; the slope along a joined side is within the terrain's limit (step_max 2.4, rough 4.6, climb 6.9); rooms sharing a cell and joined by a way are within that limit (merged from I6) | bake | k to be set from the baseline |
| I10 | Banks stand at or above water + water_below; a deck is within bridge_step of its banks | bake | 0.0 |
| I11 | found.json's land stamp is the shipped land | bake | equal |
| I7 | Every way into a space has a drawn mouth or portal | client (data) | 0 |
| I8 | A lid's underside is within 0.3 of its wall tops; the ground under a lid varies by at most 1.5 unless the lid is stepped | client | as stated |
| I12 | The rooms of a plain compass way touch, or the way is a listed exception | bake | the arrow count, per id |

**The ratchet.** A baseline JSON per invariant lists the ROOM IDS, not counts, because counts can trade one fault for
another.
- Any new id fails the check.
- `--freeze` tightens the baseline, as architecture_smoke does.
- **A new complaint must first show red in the doctor.** If it cannot, the invariant is wrong or missing, and that is
  fixed before the room is.

## The fixes, per cause

- **F1+F2+F3 (C1, C2, C3), one change.**
  - **One owner.** One baked height field is the only writer of height; floors, meshes, ways, lids, footprints and the
    eye's fallback are samples of it.
  - **The lattice.** It is aligned to the cell (samples at the centre and on the cell lines, e.g. 4 intervals a cell).
    Each room's own rectangle is seeded, so half cells stand on their own land.
  - **What is held flat.** Only an eye pad per room. The step is spread along the run, not put on the cell line.
  - **Retirements.** The client's MapElevation open-world raise and the `controls` re-solve; `tilted_plates`; the
    `place_read` allowlist, driven to 0.
  - **Limits.** They are ratcheted in the doctor rather than made hard at once, which would fail the first bake.
  - **Files touched.** tools/world_bake.py and tools/relief_read.py; src/shared/map/world_surface.gd, map_layout.gd,
    map_elevation.gd and map_terrain.gd; src/ground/*; the shader; the goldens.
  - **Data it obsoletes.**
    - hand `elevation` entries and relief_hand prominence nudges made to dodge the cell rule;
    - halves made to dodge one land per cell;
    - the `tilt_plates` area flag.
  - **First, a grep** for every assumption of 2 texels a cell (e.g. `tilted_plates`' `texels != 2`). height.bin is 2.9
    MB today and about 4x after; the Gauss-Seidel solve gets slower.
  - **USER DECISIONS.** The lattice resolution. Retiring the client solver, which changes how raised rooms and plinths
    look.
- **F4 (C4).**
  - The bake validates I5; the open-world storey rule is "stacked or worded", not "z = 0".
  - Pandora's storey is derived from the land, not from `(z - z_ref)/2`.
  - In the world frame the land is always drawn.
  - **USER DECISION.** Whether the window draws stacked storeys above the body in the open world.
- **F5 (C5).**
  - The land is never cut: floors are stamped in the bake, and the mask controls only detail and noise.
  - It is safe only after F1. Before that the land shows through floors (z-fighting).
  - The mask key includes the layout's rectangle version.
- **F6 (C6).** FEAT.51's join pass runs in the bake pipeline and fails when stale; otherwise it only moves faults.
- **F7 (C7).**
  - One pipeline script: layout, then bake, then found step 6, then the doctor.
  - A stale found.json fails.
  - This is cheap; do it early.
- **F8 (C8).** A mouth or portal for every way in, from the room graph (one record, many ways in). Cap openings are
  taken from every way into a cap.
- **F9 (C9).** The rock builders take each room's eye pad as a keep-out. It is checked at build time from the data
  geometry, and runtime does not clamp the eye.
- **Exit lines.** Ends sit on the drawn ground of their rooms (part of F1's consumer sweep).

## Plan

Costs are rough, as a share of a large token budget, with wall time. Every step has 2-3 workers at most, on a cheaper
model where it is mechanical. The whole plan is about **80-95% of a large budget, about a week**; ask the user to
approve the budget before step 3.

1. **S1, the map doctor (~8%, 4-5 h).** It delivers four things:
   - **The owner table:** every height consumer, its source today and its target source.
   - **tools/map_doctor.py:** the bake tier, I5, I9, I10, I11 and I12 map-wide in seconds, with baseline ids
     committed.
   - **A client-tier wrapper** over ground_audit plus the complaint rooms, covering I1-I4, I7 and I8.
   - **tests/map_doctor_smoke.gd:** the ratchet.

   Acceptance: every complaint of 2026-10-16 is a red row of a named invariant: 8489, 8258-8260, 8207, 116257,
   8237-8239, 9216/9217, east of 123123, Zaugurz and 8657, 8483/8484. Any complaint that is not red names a missing
   invariant before any fix begins.

   The user looks at a text table per invariant, for the block and map-wide, with their complaints marked.
2. **S8/F7, the pipeline (~3%, 1-2 h).** Stale found answers are gone. The user sees nothing new; I11 goes green.
3. **S3+S4, F1+F2+F3+F9 plus the consumer sweep (~35-45%, 3-4 days, a full-map rebake).** It needs the user's
   decisions on the lattice and the solver first.
   - It clears the most complaints: shared cells, cell-line rock, peaks and tops, ways proud or buried, flying lids,
     the eye under land or in rock, and the bridge and banks.
   - The user looks at the doctor's counts falling, then walks the block once.
4. **S2+S7, F4+F6, placement (~15%, 1-2 days).**
   - It clears the storeys (8237-8239, 8207), the arrows and 9216/9217.
   - The user looks at the doctor's I5 and I12, and decides what is drawn above the body.
5. **S5, F5, land never cut (~6%, 0.5 day).** It clears the holes and the void edges. The user looks at I3.
6. **S6, F8, mouths (~5%, 0.5 day).** It clears the second way in with no mouth. The user looks at I7.

## Acceptance

- The doctor runs map-wide (bake tier every bake, client tier sampled per commit, full nightly). Its baseline lists
  room ids, and a new id fails the check.
- Every complaint of 2026-10-16 is red before its fix and green after it, without per-room data.
- After step 3, the `place_read` allowlist is 0 and one baked field is the only writer of height.

## Validation

- Per step: the doctor's counts before and after, attached to the step's landing.
- `tools/quick_gate.sh map_doctor_smoke` plus the affected smokes.
- The user's walk of the block after step 3.

## Decisions and evidence

- **Closed done 2026-10-25, the user:** "have we finished the topic? Is there now one source for height information and decision is finished after baking? If so, close the ticket".
  Evidence found: the world's heights are the bake's (docs/tasks/archive/height-field/SPEC.md section 5; docs/current/editor-and-map-edits.md "Heights of the world (FEAT.81)"); hand
  edits are words in data/overlays/heights_hand.json, applied by the next bake. On the client `src/ground/` (GroundHeight) is the one owner, enforced by
  tests/architecture_smoke.gd. What remains is the allowlist: tests/architecture_allowlist.json still allows 69 old `height_source` reads
  (src/runtime/rooms/map_terrain.gd 20, tools/terrain_faults_probe.gd 8, src/runtime/rooms/room_plans.gd 6, and others) and 55 `placement_y` writes, now FEAT.115.
  The open decisions listed below are the 2026-10-16 audit's; the user's closing words above supersede them.

- Code readings by three readers, 2026-10-16, spot-checked by the coordinator's audit session. The lines are as quoted
  above.
- The adviser (Opus, maximum effort), 2026-10-16, on the draft of causes, invariants and plan. Its advice is adopted
  above:
  - Lead with the single root (no owner of height; the decision of 2026-10-03 reconciled by stamping; 83 allowlisted
    reads) and the misaligned grids.
  - Group the causes as R1/R2/R3, and add the cache and stale-key class and water as a fourth height.
  - Split the doctor into tiers, and reuse ground_audit rather than write it again. The baseline lists room ids, and
    every complaint must turn red first.
  - F1, F2 and F3 are one change on a cell-aligned lattice, and they remove the class only if the client solver
    retires.
  - Ratchet the limits rather than making them hard. The storey rule is "stacked or worded", validated in the bake.
    F5 waits for F1. F7 goes early. F6 runs in the pipeline.
  - The budget is 80-95% overall and 35-45% for step 3; ask for it up front.
- **Open user decisions:**
  - the lattice resolution;
  - retiring the client open-world solver (raised rooms and plinths look different);
  - the open-world storey rule, and whether storeys above the body are drawn;
  - whether the ratchet or a hard fail gates the bake.

## Handoff / resume

Updated: 2026-10-16 (Europe)
Commit: see the landing commit (branch render-audit)
Implemented: nothing; design and audit only.
Validation: none needed (docs); the gate run at landing.
Next action: the user's go and budget for S1 (the map doctor); the decisions above before S3.
Blockers / unverified: the per-invariant thresholds k (I9) and the client tier's run time are set from S1's baseline.
Proposed TODO / changelog text: "FEAT.55: why the broken spots persist -- height has no one owner (bake, layout and
client mesh each solve it; 83 allowlisted reads), placement is taken unchecked, and builders ignore the eye and the
other ways in. Plan: a map doctor with a ratchet first, then one baked height field."

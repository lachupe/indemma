---
id: "FEAT.295"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.295 — Distance dial: filler trees and canopy agree at the edge of the detail window

Type: task
Area: world/scenery
Depends on: FEAT.294
Owner: unassigned
Branch / worktree: when assigned

## Goal and scope

Spec: [distance-dial/spec.md](../../distance-dial/spec.md); facts: [code-facts.md](../../distance-dial/code-facts.md);
rows of [inventory.md](../../distance-dial/inventory.md): MapFiller, canopy, crown batches, PlaceCover, SurroundCover.

After FEAT.294 a room's own trees slide with distance, but the trees BETWEEN rooms and beyond do not, so a wood would
change character at every room's edge. Put the rest of the tree-like scenery on the same dial, so that one wood reads as
one wood from the figure to the horizon:

1. `MapFiller` (trees in cells without rooms): today 14 real trees per cell at cell distance 1-2 from a forest room and
   4-6 "crown masses" from distance 3. Its near/far rule is by distance from ROOMS; the dial is by distance from the
   FIGURE. Make its pieces AREA pieces on the dial (rank, class, the same shader path), so near the figure they are as
   today and far away small and many, matching the rooms beside them.
2. Canopy crowns of closed woods (`CanopyWood`, the `Terrain_tree_crown` batch): follow the trunks under them (size, and
   the height above ground with it).
3. `SurroundCover` tufts and `PlaceCover` families: AREA on the dial, or leave them and say why (they already sink or cut
   with distance; two distance rules on one piece must not fight).
4. The far end: where the detail window ends (8 cells) and `MapHorizon` / `HorizonView` take over, the wood's look must
   not jump. Tune the dial's far end and the filler's crown masses against each other; report what the hand-over
   distance is and what is drawn on each side of it.
5. Kit trees end at 120 units on the near and normal tiers (`NatureKit.trial_range()`): with many small far trees wanted,
   decide what replaces them beyond that (a cheap far tree shape through the same batches is FEAT.300's subject; here,
   make sure nothing vanishes in the middle of the dial's range).

Out of scope: sides (FEAT.296), buildings and landmarks (FEAT.297), ground plants (FEAT.298).

Refinements from what FEAT.294 and FEAT.303 decided (the coordinator's brief, 2026-11-17):
- Mechanism as FEAT.294's: every piece placed once by rank; rank and class in INSTANCE_CUSTOM; size and growth in the shared
  `vertex()` (`dial_scale()`); `visible_instance_count` as a saving; numbers in data/render/distance_dial.json (no second
  file); the CPU twin for anything on the CPU. A batch not drawn by a palette shader gets no ranks.
- MapFiller's near/far rule is by distance from the rooms; make its look follow the distance from the figure. Crown masses:
  keep as the far end (meeting the dial's far size and density without a step) or replace by ranked small trees; choose on
  pictures and cost, and record it.
- Filler density agrees with FEAT.303's forest density for the kind of forest beside it (ForestStand; no second table).
- Dark woods and CanopyWood rooms: trunks and crowns on the dial together (a crown keeps over its trunk), or say precisely
  why a part stays off and what it looks like at the seam.
- One owner of size per piece (SurroundCover tufts, PlaceCover families, kit trees' `visibility_range_end` 120); nothing
  vanishes in the dial's range (16 to 96 units).
- Report what is drawn on each side of the detail window's edge and tune so the wood does not jump there.

## Acceptance

- Rule: for two neighbouring points, one in a room and one in the filler beside it, the same kind of tree has the same
  size (within a small tolerance) at the same distance from the figure.
- Rule: no tree-like piece is on two distance rules at once (one owner of its size per piece).
- By eye, landscape view at 117098 and 118097: no visible edge of a room in the woods; the wood thins and shrinks evenly
  toward the horizon; nothing vanishes at 120 units.
- The picture near the figure is as before this ticket.

## Validation

- The two rule tests; pictures and the walk sequence of FEAT.294 again, before and after; instance and triangle counts.
- `tools/quick_gate.sh`, `tools/handover_check.sh`.

## Decisions and evidence

- `img/combe-today-size035-mixed.jpg`: what a mix looks like (room trees shrunk, canopy masses and filler not).
- MapFiller tiers (near/normal/far: reach 150/200/240, caps 1500/2500/2500) are budgets; keep them as outer limits.

### Build, 2026-11-17 (Opus worker, branch feat/dial-filler, on feat/active-area)
- **Mechanism: FEAT.294's, extended in the one function** (`palette.gdshaderinc` `vertex()`/`dial_scale()`, CPU twin in
  `DistanceDial`): custom .a now carries (1) a hung piece's height over the ground in its own units, by which it comes down
  with its size (`drop_at()`), and (2) `BEYOND` (-1): a piece standing in for a room's wood beyond the detail window, at
  nothing inside the window's square (global `dial_window`, sent by `DialFollow.window_square()`; twin `hidden_by_window()`).
  No second file: the filler's numbers are the tree class's, plus `filler.extra_cap` in data/render/distance_dial.json.
- **MapFiller (point 1)**: every band tree is class tree (`FillerRanks`, src/runtime/world/filler_ranks.gd): own trees as
  before near the figure, shrinking far as a room's; extra ranks (count_far - 1) per own tree, at most most_extra a cell,
  starts rising over starts[], darts of their own hash in the cell's inset, spaced by the tree class's spacing at their peak
  footprint, never on water or road texels (the cell is never a room). **Density**: a cell asks the middle of a forest
  room's span of its kind (`ForestStand`: light 7, ordinary 14, deep 15), kept by the block's `keep` curve; an ordinary wood
  asks 14 = the old CLOSE_TREES, so its cells plant exactly as before (tested). **Crown masses retired** (decided on the
  pictures and the cost): they were a far shape by the distance from the ROOMS, so a figure standing in the band's outer
  cells (the Old Forest at 3185, 117742) had 4-unit blobs beside it (`cmp/a-3185-high.jpg`, `cmp/a-117742-low.jpg` before);
  matching the dial's far end (about 80 small trees a cell at t 1) with 4-6 masses a cell is a visible step, and the masses
  cannot follow the figure without a second mechanism. Their cells now plant ranked trees; the cost is in the counts below.
- **Dark woods and CanopyWood rooms (point 2)**: on the dial with all their dressing (trunks class tree, extra ranks as any
  room); their hung crowns (`Terrain_tree_crown`, now built by one helper, `WoodCrowns`, for both) are class tree with
  their height over the ground in .a, so a crown comes down with its size and stays on its shrunk trunks (tested at every t);
  the batch's bounds reach to the ground. **Off, and why**: a dark wood's webs (a web spans the gap between two trunks, which
  stay where they stand; it hangs at most 3.2 up, under the shortest shrunk trunk, 9.5 x 0.35 = 3.3) and its eyes (end at 60).
- **One owner of size (point 3, point 5)**: a room's kit trees on the dial lose `visibility_range_end` (`trial_range()`, 120
  on the near and normal tiers): the dial owns their far look and the window's edge ends them; nothing on the dial vanishes
  inside 16-96 units (tested: no batch carrying a class has a range that begins, ends before the dial's far distance, or
  fades). The filler chunks keep their reach (150/200/240) as the outer budget. **SurroundCover tufts and PlaceCover
  families stay off the dial**: they are ground cover with their own sink/cut rule, in the land cover track's files
  (FEAT.298 decides); none of them carries a class, so no piece has two rules.
- **The hand-over (point 4)**: before, the window's 17 x 17 rooms (128 units either way of the current room) drew the wood;
  past them the distant map drew only ground, so a wood of rooms (Lorien) ended in a square at the window's edge with flat
  forest-coloured land beyond (`cmp/c-lor340.jpg`, `cmp/a-21587-low.jpg` before: the far trees stop and a flat band runs
  to the hills). Now the band also plants the lit seed cells (the forest rooms' own cells) with the same trees and ranks,
  marked BEYOND: inside the window's square they are at nothing (the rooms' own trees stand there), outside it they are the
  wood, on the dial (small and many), out to the band's reach (150/200/240 by tier, from the camera). Saving: a chunk the
  window's square covers whole leaves its Beyond_ layers undrawn (`MapFiller.cover_beyond()`; tested invisible). Past the
  reach and at map zooms whose camera is farther than the reach, the wood is the land's colour only, as before (FEAT.300).
- **117098 / Bree** (finding): the Bree region has no `filler` block; the band trees counted there (570 own in the window's
  reach) belong to another filler region's band (which one not checked). The big trees of the woods at 117098 are rooms' own trees (on the dial since
  FEAT.294) and side pieces (`SideDraw` band growth: FEAT.296), so 117098 changes little here: the far crown masses and far
  filler trees are now small trees.
- **Counts** (Forward+, 1600x1000, primitives in the frame, before -> after; filler own trees / extra ranks over the window):
  117098 low 9.56M -> 9.67M, high 2.13M -> 2.13M (570 / 1362); 118097 low 10.21M -> 10.24M (217 / 541); 117742 low 8.83M ->
  8.96M (198 / 465); 21587 Lorien low 3.27M -> 4.38M, high 0.96M -> 1.24M (1629 / 13886, most of them the rooms' wood beyond
  the window); 9819 low 3.19M -> 3.23M; 3185 Old Forest low 6.32M -> 7.07M, high 1.13M -> 1.97M (594 / 1463); zoom 340 at
  117098 19.11M -> 19.23M; the Lorien walk 3.2-3.7M -> 3.9-4.7M. A far filler tree costs about 100-300 triangles (the
  classic trees); the extra caps (near 6000, normal 12000, far 16000 a mesh) do not bind at these places. A cheap far tree
  mesh (FEAT.300) would cut most of the rise and of the rooms' own extra ranks (26k at Lorien): worth doing.
- **Pictures** (storage/dial-filler/: raw-before = 42d93776a, raw-after3 = this branch; side by sides in cmp/, walk sheets
  cmp/g-walk-before/after.jpg; raw-after = the first round, without the hand-over): near the figure as before in every pair
  (the trees round the figure at 21587, 117098, 118097, 117742 are the same); the crown masses are gone (3185, 117742,
  117098's far left); the wood past the window goes on, small and many, to the horizon at Lorien; no pop in the Lorien walk
  (21587 -> 21570) nor the Bree walk.
- **Compatibility** (raw-compat-after2, side by side with Forward+ in cmp-compat/): the same picture. Found on the way: a
  filler layer with custom data and no instance colours drew its trees black in Compatibility (raw-compat-after); its
  layers now carry white colours with the custom data (MapFiller.make_layer()).

## Handoff / resume

Updated: 2026-11-17 CET
Commit: feat/dial-filler (the gate's SHA in the pipeline); built on feat/active-area (FEAT.303) and feat/distance-dial
(FEAT.294), unlanded, with origin/main merged in: they land together.
Implemented: points 1-5 (Build, above): FillerRanks (filler trees by rank and class, density from ForestStand, crown masses
retired), WoodCrowns (hung crowns follow their trunks), dark woods and CanopyWood rooms on the dial, kit trees' 120-unit end
dropped on the dial, the rooms' wood beyond the detail window (DistanceDial.BEYOND, dial_window, MapFiller.cover_beyond()),
the filler's extra caps in data/render/distance_dial.json, filler colours for Compatibility.
Validation: tests/filler_dial_smoke.gd (fast: one wood, one owner, near as before, keep-outs, beyond the window and its
saving, crowns over trunks), distance_dial_smoke, forest_filler_smoke (the made-up map); pictures above; quick_gate (only
editor_smoke red, parked and red on the base too: its chest and Entrance Hall).
Next action: the coordinator packages it with FEAT.294 and FEAT.303. Then FEAT.296 (sides: the band growth's trees that make
most of the woods at 117098 keep their size) and FEAT.300 (a cheap far tree: most of the cost added here and by FEAT.294).
Blockers / unverified: forest_filler_smoke with the real map (map tier) not run here; frame time on the laptop preset (only
primitives measured); at map zooms whose camera is farther than the filler's reach the wood past the window is still bare
land (needs FEAT.300's cheap far trees over the whole view); the Forward+ pictures were taken before the colour fix (white
instance colours, the same picture in Forward+).

## Acceptance 2026-11-17: done

The user's words (tools/accept.py, 2026-11-17-1543.json):

> not sure about this one, but i think yes

## Validation 2026-11-20 (coordinator check)

Validation 2026-11-20 (coordinator check, main d7ac56611, Forward+, pictures in storage/check294/): pass. At Lorien the wood
past the detail window goes on small and many with no seam at the window's edge (woods/21587-wide.png, woods/21587-z170.png,
replica/c-lor170.png, replica/c-lor340.png; against storage/dial-filler/raw-after3 the wood past the window is now visible
at 340 too); the Chetwood and the woods round Bree read as one fine wood far off (woods/117098-z170.png, woods/117098-far.png);
the Old Forest near the figure as before, no crown masses, nothing vanishes at 120 units (woods/3185-low.png,
replica/a-3185-low.png). Known and out of this ticket: past the filler's reach from the camera the wood is the land's colour
only (FEAT.300: woods/3185-wide.png, mirk/9819-wideE.png far band). Seen, not from this ticket: a block of large tree crowns
floats over the hills north-west of 3185 (woods/3185-low.png top left, also in raw-after3/a-3185-low.png), proposed as its own
ticket; blocky gaps in the wood past the window north of 21587 stay at one place over every zoom (likely non-forest rooms).

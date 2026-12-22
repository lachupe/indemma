---
id: "FEAT.294"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.294 — Distance dial core: room trees few-and-big near, many-and-small far

Type: prototype, then task
Area: world/scenery
Depends on: none (FEAT.291 helps to see it, but is not needed)
Owner: unassigned
Branch / worktree: when assigned

## Goal and scope

The user, 2026-11-16: "May be it makes sense to have parameter scale or zoom and then the way single items react to it?
Rooms and geometry stays the same. Forest in the rooms has position and area, so when zoomed out, the trees become smaller,
but more multiple. Same with crops, scattered pieces (bones, broken logs, daggers etc)." And on the dial following distance
from the figure, so that the room you stand in is the near end: "lets try your approach".

Spec: [distance-dial/spec.md](../../distance-dial/spec.md). Read first: [code-facts.md](../../distance-dial/code-facts.md)
(Room trees and scenery), [inventory.md](../../distance-dial/inventory.md) section C, and the lessons in
[poc/README.md](../../distance-dial/poc/README.md).

This ticket builds the dial itself and puts ONE family on it: a room's own dressing (trees, bushes, rocks, tufts, feature
pieces: everything that goes through `TerrainDressing.lay_groups`). The other families follow in FEAT.295-299 and must
only have to say "which class am I"; so the dial's value, curves and CPU twin are built here once.

### The dial value (decided)
- `t` runs from 0 (near) to 1 (far), per point in the world: `t = max(t_dist, t_zoom)`.
- `t_dist` from the distance between the point and the FIGURE (not the camera): 0 within about one room of the figure,
  1 at about six rooms (the orbit window draws 8 cells in detail; MapFiller takes over between rooms and beyond).
- `t_zoom` from the camera's size: 0 at the play and landscape views, 1 at the far "nearby" view. So zooming out makes
  everything far, the current room included.
- Controllers: indoors, instances and miniatures are OFF the dial in this ticket (a miniature keeps its own scale via
  `MapLayout.scale_of`).
- The numbers (near, far, zoom range, the curves below) live in ONE data file, read at start, so the user can tune them
  without code.

### Classes and first curves (for this family; the full table is in the spec)
- AREA (trees, bushes, ferns, small stones, tufts): size 1.0 -> about 0.35; count x1 -> about x6.
- Counted or meaningful pieces laid through `lay_groups` (feature dressing: a stump, a fallen log, cave rubble, a lone
  boulder): size 1.0 -> about 0.6, count fixed.

### Proposed mechanism (verify with a spike before building; change it if the spike says so, and write down why)
1. **Placement once, by rank.** `build_details()` places today's pieces exactly as now: these are ranks "base". Then it
   places extra ranks through the SAME rules (the same `fits()`, roads, exits, cliffs, miniature keep-clear), each tested
   with the footprint it will have when it first shows. Extra ranks may fill the room more evenly than the border-heavy
   base (from afar a wood reads closed), but never stand on a road, an exit's gap or the walkable cross. All ranks go
   into the room's MultiMesh in rank order, at full size on the CPU side.
2. **Rank and class per instance in INSTANCE_CUSTOM** (free today: the batches use COLOR for the tint and no custom data).
   A batch without custom data, and every non-MultiMesh mesh, reads zero there = off the dial. This gates the shared
   `vertex()` in `palette.gdshaderinc` without touching walls, props or filler, and needs no instance uniforms.
3. **Size in the shader, per instance, continuous.** In `palette.gdshaderinc` `vertex()`: take the instance origin from
   MODEL_MATRIX, its distance to a global uniform (the figure's point; a global `focus_point` exists already for the
   canopy: check whether it is the same point) and a global zoom value, compute t, then
   `VERTEX *= size(class, t) * grow(rank, t)`, where `grow` raises an extra rank from zero over a short stretch of t after
   its threshold. Compute `detail_point` before the scale. Shrinking only, so the CPU-side AABB still holds. The shadow
   twin shares the material and follows by itself.
4. **Count as a saving, not as the rule.** Per batch, `visible_instance_count` is set (on `MapWindow.refresh`, i.e. per
   step) to the ranks that can be non-zero anywhere in that room at the current zoom. The picture must be the same with
   this saving switched off.
5. **A CPU twin** `size_at(point, class, rank)` with the same numbers, for anything on the CPU that asks how big a piece
   is right now (mobs standing among trees, sight, later footprints). Build-time readers (`PropSlots.occupied`,
   `PropSlots.clear_scatter`) keep using the base ranks at full size; `clear_scatter` must keep its indices in step
   with the MultiMesh now that it holds more instances.

Why this shape: nothing is re-placed while walking (positions are fixed, only size and visibility slide), there is no
per-room state to keep in step, and it works in all three renderers if INSTANCE_CUSTOM and global uniforms do (check
Compatibility first).

Out of scope: any other draw path (they stay as today, so pictures will show a mix beyond the room dressing: expected),
the camera (FEAT.291), ground cover (FEAT.298 reads this ticket's value), budgets beyond a first report (FEAT.300).

## Acceptance

Rules, each as a test on generated rooms (not on today's map numbers):
- **Near is today.** With the figure in the room and the play zoom, the room's dressing is the same pieces at the same
  places and sizes as without the dial.
- **Monotone.** For any piece, farther or more zoomed out is never bigger; for any room, never fewer pieces showing.
- **Keep-outs at every t.** No piece of any rank, at any t, stands on a road, an exit's gap, the walkable cross, a cliff
  foot or a miniature's kept-clear ground.
- **Twin.** The CPU `size_at` equals the shader's size on sample points (as the cover plan's twin equals its shader).
- **Off means off.** Indoors, in instances and in miniatures nothing changes size; a batch without rank data is untouched.
- **Saving is invisible.** Same picture with `visible_instance_count` forced to all.
And by eye:
- (a) At a far zoom (size about 170) forest rooms read as finer, denser wood than before.
- (b) In a place whose rooms carry many trees of their own (by rule: the area with the most own trees per plain forest room,
  not a dark wood or a CanopyWood room; the census of 2026-11-16 found the Golden Wood of Lorien, 5.6 a room, e.g. 21587)
  the landscape view shows the near trees as today and the far ones smaller and more; no line where it changes.
- Walking and zooming from the play view to the nearby view shows no tree popping in at full size and no crawling: judged on
  a frame sequence (the figure between rooms), not on stills.
- The woods round Old East Road Meets Greenway (117098) are judged in FEAT.295. Changed 2026-11-16 (Part 2): near Bree a
  forest room carries only about two trees of its own; the bulk of every wood in view there is MapFiller's trees and crown
  masses, which FEAT.295 puts on the dial, so the old line "from the landscape view at 117098 the woods read as many small
  trees" could not pass on this ticket alone.
- Monotone, read for the extra ranks (Part 2): an extra grows in from nothing (that is how it appears), so "never bigger
  farther off" holds for a room's own pieces at every t and for an extra once it has grown in (t past its start + grow).

## Validation

1. **Spike first (half a day at most):** one forest room and its neighbours, the mechanism above, a frame sequence of a
   walk past it and of a zoom-out, in Forward+ and in Compatibility. Report in this ticket: does it hold, what changed.
2. Then the build, the rule tests above, and pictures (off-screen, Light job) at 117098, 118097, 7649, 7646 with the
   views of poc/README.md, before and after, plus the two frame sequences. Look at every picture; note what is still a
   mix because its draw path is a later ticket.
3. Report per test place: instances and triangles in view and frame time, before and after, on the laptop preset.
4. `tools/quick_gate.sh`, `tools/handover_check.sh`. NO SLOT is incomplete, never a pass.

## Decisions and evidence

- Decided by the user 2026-11-16: the dial follows the figure; rooms, land, roads and water never change; the idea goes
  ahead for all families, in steps.
- From the POC: one global factor is wrong (near trees look like saplings); jittered copies make square patches and stand
  on roads (hence "same rules, by rank"); the far gain is real (`img/bree-junction-low-size06.jpg`).
- Traps found in the code read (details in code-facts.md): the palette `vertex()` is shared by walls, props and filler;
  COLOR is taken by the tint; a GPU upscale would be culled, so the CPU size is the largest size; kit trees have
  `visibility_range_end` 120 on the near and normal tiers (far woods beyond that are MapFiller's, FEAT.295);
  `PropSlots.clear_scatter` edits instances by index; INSTANCE_CUSTOM is NOT free everywhere: one batch in
  `terrain_dressing.gd` (search `use_custom_data`), `map_horizon.gd` and `map_lighting.gd` already use it, so check what
  for before choosing channels and the "zero means off" gate; the global `focus_point` exists (project.godot, used by
  `palette_canopy.gdshader`, sent from `map_explorer.gd`): confirm it is the figure's point before reusing it; dark-wood crowns use `palette_canopy.gdshader` (its own dissolve)
  and the crown batch must stay over its trunks when both shrink (scale the crown's height above ground too).
- Open, decide while building and record here: the curve numbers; whether extra ranks fill the room's middle; whether
  rocks thin or only shrink; how a room that is being built or rested gets its count.
- If the shader route fails in Compatibility: fall back to rewriting a batch's transforms when its room crosses a
  distance band (coarse bands, a short tween), and say so here. Do not keep two mechanisms.

### Spike, 2026-11-16 (Opus worker, branch feat/distance-dial)
**Verdict: the mechanism holds** (Forward+ and Compatibility; cost negligible), with one finding that limits what it shows
at the test places (below). Built exactly as proposed, points 1-3 (no `visible_instance_count`, no data file, no CPU users yet).
- Checks first: (1) INSTANCE_CUSTOM is free on the `lay_groups` batches: the three users with custom data (eyes batch in
  `watch_eyes`, `map_horizon.gd` tiles, `map_lighting.gd`'s warm-up batch) draw with their own shaders or set no data on a
  palette material (the warm-up reads 0 = off); `LocalSpaceRoot` copies custom data into miniature patches, so miniature
  rooms get no ranks (`DialRanks.on_dial`). (2) `focus_point` is the figure's point (`map_explorer.gd`: the actor's
  position + 0.8 up, the camera's focus when the actor is hidden); its declaration moved from `palette_canopy.gdshader`
  into `palette.gdshaderinc` (now shared). (3) INSTANCE_CUSTOM and global uniforms work in the Compatibility renderer:
  same share of pixels changed as in Forward+ (117742 low: 1.3% Forward+, 1.7% Compatibility; 118097: 1.6% both), walls,
  props and the miniature untouched in both, so a mesh without custom data reads 0 there too.
- What changed: `TerrainDressing.lay_groups`'s keep-out filters moved verbatim to `DressingKeepOuts.apply` (rooms/) so
  extra ranks go through them too; `DialRanks.extra_trees` (rooms/) places EXTRA x the room's trees from a draw of its own
  (`:dial-ranks-v1`, so the base draw is untouched), uniform over the room (reach 6.7), through `TerrainDressing.add()`
  (`fits()`: walkable cross, roads, trunk rule) with the footprint at its first showing, a spacing of 0.7 x the summed
  footprints, kind and scale copied from a random base tree; then the same keep-outs. Base first, extras after in one
  MultiMesh per kind, custom `(start, class, 0, 0)`; meta `dial_base` = base count; `PropSlots.occupied` reads only the
  base (clear_scatter still walks all poses, indices match). Shader: `dial_scale()` in the shared `vertex()`, after
  `detail_point`. `DistanceDial` (world/) holds the numbers, `size_at()` twin, and sends `dial_zoom` from
  `CameraController.frame_view()`. Off: dark woods, CanopyWood tiers (lay_groups' `deep`), miniatures, instance frames.
- Numbers (hard-coded, `DistanceDial` and the shader): t_dist linear 16 -> 96 units from the figure; t_zoom
  log(size/40)/log(300/40) clamped (0 at play 21 and landscape 36, 1 from 300); AREA size 1.0 -> 0.35, POINT 1.0 -> 0.6
  (unused yet); EXTRA 5 (placed: about 3.3x, spacing and keep-outs reject the rest); extra starts spread evenly over t
  0.05..0.85, each grows over 0.15 of t.
- Finding: **room dressing is a small part of the woods seen round Bree.** In the window at 117061 there were 79 FOREST
  rooms (none dark wood or CanopyWood) carrying 144 base trees in all (about two per room; the rest of the trees fail
  `fits()` or are not planted); the woods that fill the pictures are MapFiller's trees and crown masses (FEAT.295). So
  the dial's change at 117098 is subtle at the landscape view: a few far trees smaller and a few small ones added; at
  zoom 170 the forest rooms visibly turn into finer, denser wood. The by-eye acceptance at 117098 needs FEAT.295.
- Cost (Forward+, 1600x1000, desktop, primitives in view; frame times noisy on a shared machine, not trusted):
  117098 low 8.49M -> 8.56M, high 1.90M -> 1.91M; 118097 low 9.00M -> 9.08M; 117742 low 7.91M -> 8.02M; walk frames
  +0.5..1%; zoom 340 17.50M -> 17.58M. Instances: +479 tree instances over the window at 117061 (144 base). Draw calls
  +0..60. Hidden ranks are degenerate triangles (still submitted): the `visible_instance_count` saving is for the build.
- Pictures (storage/distance-dial/, before = `MUME_DIAL=off`): raw-before, raw-after (25 views each: a-*, b-walk00..10
  along the Old East Road 117098 -> 3406 looking north over the wood, c-zoom021..340 at 117098), raw-compat-before/after
  (a-*), side-by-sides in cmp/. Near is as today in every pair (117098, 118097 miniature, 117742 high views identical
  round the figure); no extra seen on a road. 118097 replaced in judgement by 117742 Winding Forest Trail (plain forest).
- Not judged from frames: popping and crawling while walking. The capture places the body only on rooms, a room per frame
  moves a tree's t by up to 0.2, more than the grow stretch; in play focus_point glides with the figure, so growth is
  continuous, but a moving capture (body between rooms) is still needed.

### Build (Part 2), 2026-11-16 (Opus worker, branch feat/distance-dial)
- **Numbers in one data file** `data/render/distance_dial.json`, read once for the process (`DistanceDial.numbers()`,
  `JsonFile.fixed()`; no static state: a map's catalogue may keep other numbers, `DistanceDial.use()`, for the tests and
  tools), sent to the shaders as global uniforms (`dial_reach`, `dial_grow`, with `dial_zoom` and `focus_point`, by
  `DialFollow`, which MapExplorer holds and asks each frame). Its `on` replaces the spike's `MUME_DIAL=off`; its `saving`
  false draws every rank. Pictures of before: `world_capture.gd --dial=off` (and `--dial=all` for no saving), which draws
  the window again with the switch. The shader reads a piece's far size from its custom data (`.b`), so it holds no class
  table: custom = (start, class, size_far, 0).
- **Numbers chosen**: t_dist 16 -> 96 units from the figure; t_zoom log(size/40)/log(300/40) (0 at the play 21 and
  landscape 36 views, 1 from 300); grow 0.15; extra starts 0.05 -> 0.85. Classes (size at t = 1, count far, most extras a
  room, reach, spacing): tree 0.35, x6, 90, 6.7, 0.7; undergrowth (bushes, plants, ferns, reeds, tufts, flowers) 0.35, x4,
  120, 7.2, 0.5; stone (a rock piece reaching at most 0.5) 0.45, x3, 30, 7.2, 0.7; rock 0.6, x1; piece 0.6, x1.
- **Classes** (`DialRanks.class_of()`) for every piece through `lay_groups`: area pieces tree/undergrowth/stone with size and
  count; counted or meaningful pieces with size only: rock (boulders, crags, tors), piece (stump, log, log_small
  and everything of the feature catalogue's dressing, FeatureDressing); GROUND_PIECES (mound, slab) off.
- **Rocks: only shrink** (decided 2026-11-16): a bigger rock is class rock, never multiplied: a room's rock stands in
  composed groups (FEAT.91 package 19: "fewer, larger, grouped, never in a row"), and extras would break them; small stones
  (reach at most 0.5, at most a unit across) are scattered ground cover and thin in as area pieces. A cluster of rocks
  shrinking each about its own foot opens small gaps between them far off (not seen in the pictures; FEAT.297 may anchor
  groups).
- **Off**: what stands against a cliff face (FeatureDressing's overhangs and arches, `DialRanks.FIXED`): shrunk about its
  own foot it would leave the face and an overhang's top would float over its crags. A batch whose material is not the
  palette's (the fallback sphere of a checkout without the pack) gets no extras: they would stand at full size near.
  Dark woods and CanopyWood rooms (all their dressing) stay off; their crowns and trunks join in FEAT.295. Miniatures,
  instances and indoor rooms are off (`DialRanks.on_dial()`).
- **Extra ranks** (`DialRanks.extras()`), per class, from a draw of their own (`:dial-ranks-v2`): (count_far - 1) per own
  piece, up to most_extra; each slot has its start (rising), and is placed through `TerrainDressing.add()` (cross, roads,
  trunk rule) and `RoomExits.in_stairwell()` with the largest footprint it ever has (`DistanceDial.peak()`: the size at its
  start), spaced from its class's pieces (a cell grid, `DialRanks.Crowd`), kind and size copied from a random own piece;
  then the same keep-outs (`DressingKeepOuts`). Later slots are smaller when they first show, so they fit closer to the
  middle: the room fills more evenly than its own pieces (whether extras fill the middle: yes, as far as the cross allows).
  Their colours are drawn from a draw of their own (`:dial-colours`), so the room's own colours stay as they were (the spike
  drew them from the room's draw and shifted every later batch's colours).
- **The saving** (`DialFollow`): each batch with extras draws `visible_instance_count` = its own + the extras whose start is
  under the largest t any of its feet can have before the next count (the farthest corner of its feet's box + SLACK 6, the
  zoom rounded up to the next 1/20). Counted when the window steps (`MapWindow.revision`) or takes in rooms, the figure moves
  3 units, or the zoom enters another band (MapExplorer each frame through DialFollow; no MapWindow change). A batch built since its room was
  counted draws all (the default), a room being built or rested keeps all or its last count until counted.
- **CPU twin**: `DistanceDial.size_at(numbers, t, custom)`, `t_at()`, `size_now(numbers, point, class, start, focus, zoom)`. Today no runtime
  reader asks how big a room's dressing piece is now (PropSlots.occupied and clear_scatter are build-time and read the own
  pieces at full size, as decided; mobs and sight read band pieces and marked rock only); the twin is used by the placing
  (peak footprint), the counts and the tests, and is the API for FEAT.295-299.
- **Tests**: `tests/distance_dial_smoke.gd` (fast, made-up rooms of every outdoor terrain): near is today (places and sizes
  as with the dial off; colours cannot be read back headless), monotone (as read above), more pieces far than near,
  keep-outs at every t for every extra (cross, roads, stairwell), off means off (dial off, miniature, indoors, no class),
  the saving is invisible (an undrawn rank is at nothing for the figure anywhere within SLACK and any zoom up to the
  counted). `tests/distance_dial_twin_smoke.gd` (capture tier): the shader's drawn size of 44 squares at two zooms equals
  `size_at()`: worst 0.011 of a piece (under a pixel) in Forward+ and in Compatibility.
- **Pictures** (storage/distance-dial/, side by sides in cmp2/; before = `--dial=off`): raw-p2-before/after (a- stills,
  c-zoom021..340 at 117098, w-low/w-mid0..8 the figure 0..1 of the way 117098 -> 117097 by 2 units a frame, p-21587 low,
  mid, far), raw-p2g-before/after (g-low0..8: 21587 -> 21570 in the Golden Wood), raw-p2-compat-before/after (a- stills,
  Compatibility), raw-twin (the twin test's own pictures). Judged: near is as today in every pair; at 21587 the near trees are
  as today and the far ones smaller and more (b); at size 170 the Golden Wood's rooms are finer, denser wood, at Bree subtle
  (most of that wood is MapFiller's: FEAT.295) (a); no piece pops in either walk (an extra grows over 0.15 of t, about 12
  units of the figure's way, so 2-unit frames show it growing, not appearing); Compatibility as Forward+. Still a mix: the
  MapFiller trees and crown masses, CanopyWood crowns, side bands (hedges, rock runs) and buildings keep their size.
- **Saving invisible, by picture too**: `--dial=all` (every rank drawn) against the saving at 117098 low and 21587 low: 0.0007%
  and 0.004% of pixels differ (noise; 15418 and 19004 drawn against 14467 and 17476). raw-p2v-on/off/all.
- **Counts** (Forward+, 1600x1000, the window's dressing and the frame's primitives; frame times on the shared machine are
  noise and are not a result): 117098 low own 5164 -> drawn 14467 (10254 extras placed), primitives 8.49M -> 8.88M; 117098
  high 1.90M -> 2.00M; 118097 low 6237 -> 14995, 9.00M -> 9.58M; 117742 low 5956 -> 14971, 7.91M -> 8.33M; zoom 340 at
  117098 17.60M -> 18.87M (15418 drawn); 21587 low/mid/far (5891 own; 13113 extras placed) drawn 17476/17575/18567, primitives 2.72M -> 2.86M, 4.57M -> 4.93M,
  6.04M -> 6.41M.
  The saving draws all but a few hundred extras in these views: the window reaches 8 cells, and nearly every room but the
  figure's own lies past the first extra's start (t 0.05 at 20 units).
- **Why `dress_forest` plants about two trees a room near Bree** (read, not changed): `fits()` wants the crown clear of the
  walkable cross on BOTH axes (|x| and |z| minus the crown's reach at least 2.5), so a kit tree of reach about 2 fits only in
  the four corner squares (about a tenth of the candidates' area), and the loop tries only the first `trees` candidates,
  dropping each one that fails instead of drawing again.

## Handoff / resume

Updated: 2026-11-16 CET
Commit: feat/distance-dial (see the branch head; the gate's SHA in the pipeline)
Implemented: Part 2, points 1-7 of the build (above): data file, classes for every lay_groups piece, extra ranks for area
classes, the saving, the CPU twin, off rooms kept off, the rule tests, the spike's switch removed; world_capture.gd
`--dial=off|all` and `--view=...:TOWARD@SHARE` (the figure between rooms).
Validation: tests/distance_dial_smoke.gd (fast), tests/distance_dial_twin_smoke.gd (capture, Forward+ and Compatibility),
pictures above; tools/quick_gate.sh PASSED (5 of 5 tests, 73 python modules); tools/handover_check.sh in the hand-over report.
The map-tier tests that build rooms (counts of a room's dressing) were not run here: the package's run has them.
Next action: the coordinator packages it. Then FEAT.295 (MapFiller trees and crown masses, dark woods and CanopyWood rooms:
"which class am I", DialRanks/DistanceDial as they are), where 117098's woods are judged.
Blockers / unverified: frame time cost on the laptop preset (only primitives and counts measured here).

## Acceptance 2026-11-17: done

The user's words (tools/accept.py, 2026-11-17-1543.json):

> This works great, even better then I expected. We need to fix a few sore pieces, like this some trees and some buildings. And it will be gorgeous

## Validation 2026-11-20 (coordinator check)

Validation 2026-11-20 (coordinator check, main d7ac56611, Forward+, pictures in storage/check294/): pass. Lorien 21587 low
(woods/21587-low.png): the trees round the figure big as before, the far ones smaller and more, no line where it changes;
at size 140 and 170 (woods/21587-wide.png, woods/21587-z170.png, replica/c-lor170.png) the Golden Wood's rooms read as fine,
dense wood; Bree at 170 (woods/117098-z170.png, replica/c-zoom170.png) finer wood, still subtle there as the ticket says. Walk
frames with the figure between rooms (sides/w21587-0.33/0.66/1.png from woods/21587-low.png; sides/w117098-0.25..1.png): no
tree pops in at full size, near trees grow as the figure comes. With FIX.578 and FEAT.319 on main: no holes at the detail
window's edge, the woods past it read as woods; 2492's named tree still stands far off (woods/2994-from.png,
woods/2492-wide.png, the same as storage/feat319/after7).

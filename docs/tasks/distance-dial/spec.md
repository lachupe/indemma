# The distance dial and the landscape camera (spec, draft 1, 2026-11-16)

From the scale discussion with the user, 2026-11-16 (the user: "sounds solid", "go for all tickets now"; tickets may be
refined after the first developments). Follows FEAT.104 (SCALE.md, 2026-10-23) and replaces its outdoor part.
Beside this file: [map](map.md) (tickets, order, decisions, fog), [inventory](inventory.md) (84 outdoor draw paths, a class
and a hook for each), [img/](img/) (test pictures), [poc/](poc/README.md) (the throwaway hack and how the pictures were taken).
Full-size test pictures: sibling `storage/scale-poc/` (scratch, may be gone).

## What was dropped
- A 160-unit room grid: same picture as shrinking objects, at the cost of every bake and test.
- One global shrink factor: near things look like saplings and sheds; only the far land gained (raw-s06).
- Two drawings of a room (land view / play view): a visible swap.

## The idea
Rooms, land, roads, water stay as they are. Every other outdoor thing has a **dial value t** from 0 (near) to 1 (far) and a
**class** that says how it reacts to t. Nothing is replaced; things slide.

### The dial value
- `t_dist`: distance from the player, 0 inside about one room (the playable area), 1 at the edge of the rooms drawn in
  detail (MapWindow.EYES_REACH, 5 rooms), so the far end meets what MapFiller / MapHorizon already draw.
- `t_zoom`: how far the camera is pulled out (0 at the play view, 1 at the travel/overview zoom).
- `t = max(t_dist, t_zoom)`. Low camera: near rooms few-and-big, far rooms many-and-small in one frame. High camera:
  everything far.
- **Controllers** can force t: the room you stand in forces 0 (the playable area is the near end of the dial, not a
  second drawing); a miniature forces its own value on what stands in it (as it forces a zoom today via
  MapLayout.scale_of); indoors and instances are outside the dial. Moria's great halls: later.

### Classes and first curves (size near -> far; to be tuned on pictures)
| Class | Examples | Size | Count | Notes |
|---|---|---|---|---|
| AREA | forest trees, bushes, scattered bones/logs/stones, tufts, crops and ground plants | 1.0 -> 0.35 | x1 -> about x6 | by rank, see below; keep-outs (roads, exits, the room's middle) hold at every t |
| AREA on a line | hedges, walls, fences, rock lines, thickets: they fill and close a volume along a side | height 1.0 -> 0.5 | length fixed | "closes" pieces are never cut; at t=0 the height rule for a closed side holds |
| POINT | well, signpost, lone boulder, shed, cart | 1.0 -> 0.6 | never multiplied | interactive ones may follow CRITICAL |
| STRUCTURE | houses, buildings | 0.8 of the room -> 0.45 | never multiplied | shrink a whole building about its centre; yard ground and a path from each door to the room's exit |
| LANDMARK | entrances, cave mouths, towers, town miniatures, giant landmarks | 1.0 -> 0.8 | - | must agree with HorizonView's far rule (landmarks keep a screen angle) |
| FIXED | land, hills, mountains, water, roads, bridges, ships, gates | - | - | untouched |
| CRITICAL | player, players, mobs, loot, corpses | true size | - | a floor on screen size, then hold; importance decides who keeps a label |
| SCREEN | labels, name plates, rings | - | - | pixel-sized already; add importance as in the far area view |
| INDOOR | under a lid, in an instance | - | - | outside the dial |

### How AREA things slide (the cheap way)
Every possible piece is placed once, at the densest level, sorted by a fixed rank. The first pieces (rank 0..n) are
today's trees at today's places. A chunk shows `count(t)` pieces (MultiMesh `visible_instance_count`, no shader cost for
hidden ones) at `size(t)` (per-instance in the shader from distance, as SurroundCover and CoverClutter already do). A
newly shown piece grows from zero, so nothing pops. Positions never move, so mobs, keep-outs and sight tests keep one truth.

## Where it hooks (from inventory.md)
- `TerrainDressing.lay_groups` + `BatchPoses`: all room trees, bushes, rocks, tufts, features, bands, marks, canopy.
- `SideDraw.poses_of` / `build_tile` + `SideKitDraw.build`: every baked side piece.
- `MapFiller` chunk builder and `PlaceCover`: scenery between and beyond rooms; must use the far end of the same curves.
- `PortalIcon.place_model`, `MapProps.place` / `Placement.place`: entrances, towers, houses, props.
- `CoverClutter` (land cover track): ground plants; already the nearest thing to the dial.
- `NatureKit`: where tree/bush/rock models and heights are chosen; a cheap far tree shape belongs here.
Hard or fixed: merged bank mesh, land, water, the town model (holds its size anyway).

## Load budget (the "many more" problem)
- Count grows only inside the detail window (about 120 rooms). At x6 and a 20-triangle far tree that is tens of
  thousands of instances, a few hundred thousand triangles: to be measured on the ThinkPad, not assumed.
- Hidden ranks cost nothing (instance count, not shader discard). Far trees cast no shadow (already TREE_SHADOW_NEAR).
- Existing per-drawer reaches and caps (SideDraw 130/190/250, MapFiller 150/200/240, PropDetail 45/70/110) stay as the
  outer limits; the dial works inside them.
- Each step reports instances, triangles and frame time before/after on the two test areas.

## Steps (each small, pictures after each)
| # | Step | Size | Depends |
|---|---|---|---|
| FEAT.291 | Low third-person outdoor view as a selectable mode; near trees/hills in front of the figure fade; exits still read | S-M | - |
| FEAT.292 | WASD relative to the camera (design first) | S | FEAT.291 |
| FEAT.293 | Third person indoors: cutaway of lid and near walls (short study first) | M | FEAT.291 |
| FEAT.294 | Dial core (t from distance and zoom, controllers) + room trees by rank; test areas north of Bree and Grey Mountains; a short moving capture | M | - |
| FEAT.295 | Filler and canopy agree with FEAT.294 at the window edge | S-M | FEAT.294 |
| FEAT.296 | Sides: height by t | M | FEAT.294 |
| FEAT.297 | Buildings at 0.8 with yard and door paths; far shrink; landmarks' rule | M | FEAT.294, FEAT.271 |
| FEAT.298 | Ground cover and near ground detail under the dial | M | FEAT.294, land cover track |
| FEAT.299 | Figures, mobs, loot: screen-size floor; label importance | S | FEAT.294 |
| FEAT.300 | Budget pass on the ThinkPad | S | FEAT.295-298 |

## Ground cover under the dial (answers from the Land and skins session, 2026-11-16)
- Standing pieces (stalks, clumps, models, tufts) can follow the dial without redoing the work: plan each 2x2-cell chunk
  once at the finest level, give every instance a rank (INSTANCE_CUSTOM), let `cover_clutter.gdshader` choose size and
  visible ranks from distance and zoom uniforms. Never re-plan per frame (about 1.6 ms per cell).
- Ground patterns in the land shader (crop row spacing, patch size, the "few" blob) say WHERE things are and must stay
  fixed, or stripes swim as you walk. Stalks stand on the furrow ridges: size may follow the dial, spacing may not.
- Figure-scale clearances (2.5 units round a room's middle, paths, water, slopes) stay fixed.
- ThinkPad budgets are counts per view (12k clumps, 220 models): more ranks far away needs new numbers.
- Near ground detail: two texture scales today (3.2 and 13.7 units), soft below a size of 0.35. A third, finer scale
  (about 0.8 units, within 20-30 units of the camera, behind a quality flag) is cheap; Land and skins offers to take it
  as a small step.

## Open questions
1. Is t driven by distance from the player or from the camera? (Player: steady when the camera turns. Proposed.)
2. Curves per class: the numbers above are guesses from three test pictures.
3. Shimmer while t changes (walking, zooming): stills cannot show it; FEAT.294 needs a moving capture.
4. Buildings entered on the world grid (not instances): doors and paths at 0.8.
5. Tests that measure sizes (closed side height): checked at t=0.
6. Great underground halls (Moria): own discussion.

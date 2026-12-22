---
id: "FIX.57"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.57"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2149-2199"
closed: "2026-11-02"
---

# FIX.57 Every town closed in by walls; the Grey Havens lighthouse (1648) open on two sides

## Current triage

Closed town sides/lighthouse improved; remaining classification/closure cases keep provenance.

Evidence: ["TODO.md:2149 (live snapshot 2026-10-12)"]

## Night havens pass (2026-10-15, mume-da/night-havens): what is left, diagnosed

Re-checked on origin/main 6a41807b8: the built parts hold. town_sides_smoke is green (0 open sides with no way out in
37 towns, no free door, Bree's hedge edge, the lighthouse's walls); both lighthouses stand as towers, now held by
havens_block_smoke's lighthouse_checks() (FIX.58's commit), and Harlond's Lighthouse Pub under the tower is roofed
(FIX.50's commit tonight).

What is left is the user's decision of 2026-10-04, "by the town's words": a town that names no wall closes its outer
edge with house backs and fences or low walls, not the dressed stone every closed street side gets now. A probe tonight
(TownEdges.clusters(), then per town its open CITY street sides with no way out that look out of the town,
MapPresentation.outer_side(), and the wall words of its rooms):

| Town (lowest room) | Rooms | Outer street sides | Its words name |
|---|---:|---:|---|
| Harlond East Gate (1122, the Grey Havens) | 147 | 84 | city wall 16, rampart, great wall |
| Outside the North Gate of Tharbad (11215) | 209 | 74 | city wall 12 |
| Pier on the Bruinen (7989, Rivendell) | 196 | 40 | nothing |
| Old East Road (117072, Bree) | 163 | 40 | hedge 4, fence 8 (town_edge hedge, built) |
| Ruined Park under the High Cliff (3851, Fornost) | 206 | 37 | city wall 8, palisade, battlements, ramparts |
| Ferry Dock (1720, Forlond) | 59 | 32 | city wall 3 |
| Peleryn of the Guards (21957, Lórien) | 9 | 21 | nothing (Lórien's own wall rooms: Eastern Wall, On the Wall) |
| The Shipyards of the Teleri (1792), House of Finwe (1823), Shapers' Board (113223) (Valinor) | 78 | 39 | nothing |
| An Unstable Watchtower (14411, Dunland) | 38 | 15 | earthworks 5, ramparts 2 |
| Cobblestone Road (4724, Weathertop) | 7 | 9 | nothing (ruins) |
| A Small Forge (21985, Lórien) | 6 | 8 | nothing |
| Entrance to the Village (5428, Old East Road), Entrance to the Ruins (120599) | 40 | 14 | nothing |
| Hobbiton Village (2423), Hobbiton North Place (2437), Frogmorton (1918) (the Shire) | 29 | 11 | nothing |
| Inside the Settlement Walls (9548) | 28 | 5 | its name: walls |
| others (Narrow Stone Bridge, Eastern Wall, On the Wall, Hall of Swords, A Dirty Street, Vig's Shop) | | 1-6 each | |

So the walled towns (the Grey Havens, Forlond, Tharbad, Fornost, Dunland's earthworks, the settlement) keep the stone
they have; the towns to change are the Shire's villages, the Stoor village of the Old East Road, and, if the user
wants low walls there, Rivendell, Lórien's and Valinor's terraces.

How to build it (recommended; not done tonight): a town_edge of "fence" for an area (data/overlays/regions.json: the
Shire, the Old East Road), drawn with Y.10's fence side kind, which exists now (SIDE_KINDS "fence", drawn as a band
by RoomBands/side_kind_bands.gd):
- src/shared/map/overlay_schema.gd: `town_edge` takes "fence" besides BOUNDARY_KINDS (a type of its own; today it is
  `boundary_kind`, stone/rock/hedge/none, so a "fence" is refused). **Claimed tonight by package "waters"
  (mume-da/night-waters)**, which is why this waits.
- tools/found_gd/rooms/map_presentation.gd local_boundary(): an edge of "fence" is the coarse kind "hedge" with `town_edge`;
  _side_style_body(): where no side kind is stated, such a side's style is {"kind": "fence"} (so RoomBands draws the
  fence band instead of the hedgerow, and room_sides' TOWERING hedge never applies).
- tests/town_sides_smoke.gd town_edge_checks(): Hobbiton's outer street sides are fence, not stone; a side towards a
  house or a street stays the town's wall.
"Low walls" for the elven towns have no kind yet (a low dressed-stone piece, as FIX.71's parapet): FIX.71 option (a)
would give one, and the elven towns could take it then. The single outline per town (the union of its rooms) stays
the design question it was.

## The fence town edge, built (2026-10-15, second pass, mume-da/night-havens2)

The recipe above, for the towns of the census that name no wall: the Shire's villages and the Stoor village of the Old
East Road. The walled towns (the Grey Havens, Forlond, Tharbad, Fornost, Dunland's earthworks, the settlement) state
nothing and keep their stone; Bree keeps its towering hedge.

- data/overlays/regions.json: the areas "the Shire" and "the Old East Road" state `town_edge: "fence"`.
- src/shared/map/overlay_schema.gd: `town_edge` is a type of its own (TOWN_EDGE_KINDS: the coarse kinds and "fence").
- tools/found_gd/rooms/map_presentation.gd: local_boundary() makes such an outer street side the coarse kind hedge with
  `town_edge`. side_style() gives it the fence side kind where no reading names the side, from either room
  (town_fence(), TOWN_FENCE_EVIDENCE).
- src/runtime/rooms/room_sides.gd: a fenced town edge never gets the towering hedge's meta.
- src/runtime/rooms/room_bands.gd: a full-size room bands it as Y.10's fence (SideKindBands.fence()). A room drawn small in a
  village's miniature bands no side, so it builds a post-and-rail run from corner to corner instead
  (build_fence_run(), a country gate's RoomDoors.fence_mesh() with no gate), where it would otherwise have built the
  country's hedgerow.
- data/overlays/readings.json: The Castle Square (5086, mume:14532427), a castle's courtyard in the Old East Road's
  area, keeps its stone west and east by a hand's `boundaries`.
- Headless, 18 outer street sides go from dressed stone to fence: the Shire 9 (Frogmorton 1918 and 1919 south,
  Hobbiton 2427 and 2428 south, Woodhall 2840 south, Stock 3023 south, Newbury 3130 south, the Fish Market of Dwaling
  17242 south, A Landing 17243 south) and the Old East Road 9 (5428 east, 5429 north and east, 5430 north, 5434 west
  and south, 5435 west, 5437 north and east).
  - Built in the window: 5 as the fence band (1918, 1919, 2840, 3023, 3130) and 12 as the fence run in miniatures.
  - A Landing's south side is its waterfront deck's, open onto the River, as before.
- Held by tests/town_sides_smoke.gd town_fence_checks(). It checks the areas' sides are hedge with the fence style,
  each built as a band or a fence run (never stone, never the towering hedge), 5086 stays stone, and the Grey Havens
  and Fornost state no edge. 76 checks green.
- The found dry run shows no entry from this change (the same 9 entries as FIX.50's second pass): `town_edge` and
  `boundaries` are not statements the space rules read.
- Not done: "low walls" for the elven towns (Rivendell, Lórien, Valinor). They have no piece yet (FIX.71's parapet
  would be one) and keep their stone. The single outline per town stays a design question.

## The elven low wall town edge, built (2026-10-15, night-walls, branch feat/wall-pieces)

The user's decision (2026-10-15): "yes, please, use meshy for generation": an elegant low stone wall for the elven
towns. Built by the town's words, as the fence: the elven towns that name no wall, Rivendell and Valinor (the census
above: "nothing"), close their outer street sides with it. The Grey Havens, Forlond and Harlond (one area, "the Grey
Havens", whose rooms name a city wall 16 times, a rampart and a great wall) state no edge and keep their stone, by the
user's rule of 2026-10-04; if the user wants the low wall there too it is one line, `town_edge: "low_wall"` on the area
in data/overlays/regions.json (question for the look). Lórien (Silvan, building in wood, with its own wall rooms) is
left as it is.

- The piece: assets/wallkits/low_walls/low-wall-elven.glb, a 4-unit section of pale smooth-cut stone, 1.0 high and 0.5
  deep, a flared footing, a carved leaf and vine band and a rounded coping, flat ends, two-sided. Meshy: picture
  elven/walls/low-garden-wall, an image-to-image edit of the ChatGPT garden wall elven/walls/garden-wall
  (nano-banana-2, 6 credits), image-to-3D meshy-t2 (15), job storage/meshy/wall-elven-low; meshy_finish.py --smooth
  --texture 1024, fit_box.py, bisect_mirror.py. Provenance: pack meshy-low-walls-2026-10-15.
- data/overlays/regions.json: the areas Rivendell and Valinor state `town_edge: "low_wall"`.
- src/shared/map/overlay_schema.gd: TOWN_EDGE_KINDS takes "low_wall"; SIDE_KINDS "low_wall" (and FIX.71's "parapet").
- tools/found_gd/rooms/map_presentation.gd: local_boundary() makes such an outer street side the town's stone with `town_edge`
  (TOWN_LOW_WALL_KIND); side_style() gives it {"kind": "low_wall"} where no reading names the side, from either room
  (town_low_wall(), TOWN_LOW_WALL_EVIDENCE).
- Built outside the band body (the side stays coarse stone, no band draws it): RoomSides.build_side() builds a
  straight row of the piece from corner to corner (src/runtime/rooms/low_wall_run.gd, LowWallRun, nodes "LowWall") in place of
  the kit's room-high wall, full-size and in miniatures alike; RoomSides.walled() says it is not room-high.
- Headless on adra.xml: 68 outer street sides go from the elven kit's dressed wall to the low wall, Valinor 47 (1792 to
  1838, 95764, 95765, 113227 to 113234), Rivendell 21 (7989, 8010, 8043, 8050, 8062, 18141 to 18147 south along the
  balconies and the river, 104122, 104131, 104152).
- Held by tests/town_sides_smoke.gd town_low_wall_checks(): those areas' outer sides are stone with the low_wall
  style, every one built as LowWall pieces only, under 1.2 high; the Grey Havens states no edge. 79 checks green.

## The Grey Havens' edge, answered (2026-10-15, walls2, branch feat/wall-pieces-2)

The user: "Grey Havens/Forlond/Harlond: do they have human wall atm? Then yes, add elven wall." Checked headless on
adra.xml: they have not. The area "the Grey Havens" (Harlond, Forlond and the havens between) states culture elven
(data/overlays/regions.json), so its 40 outer street sides of stone (open CITY rooms, not indoor, sides with no way out
that look out of the town) all wear the elven kit's dressed wall (WallKitRule), none the stone of Men. So nothing
changes: they keep the elven kit's wall, which is their city wall ("city wall" 16 times in their words); no
`town_edge` is stated. Held by tests/town_sides_smoke.gd town_low_wall_checks() (the Grey Havens' outer stone sides
are the elven kit, 30 or more). The wall tops on that wall take the elven parapet (FIX.71). Caras Galadhon's wall:
FIX.212.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2149–2199

- **FIX.57 Every town closed in by walls; the Grey Havens lighthouse (1648) open on two sides** (F M · U H · I H · C M)
  *the user, screenshot 2026-10-03: "I think we should make all city covered by walls, somehow"*. Inside the
  Lighthouse (1648, 35,-88), north of the Light Jetty (1647), draws as an open paved yard with no wall on its west
  and north, running out onto bare land; the lighthouse tower stands beside it as a model. Its words: walls of solid
  stone, a spiral staircase up, a trapdoor down (1705 up, 1706 down: over and under it, FIX.52). Two parts:
Built 2026-10-03..08 (branch walls): 1648 a stone room, both lighthouses towers, every town side with no way out closed, Bree's towering hedge and the gates' leaves hung; history in docs/history/todo-done-2026-10.md
  - **Every town's outer edge closed**: a side of a town room (CITY, or a building of a town) that faces no room, or
    faces land outside the town, gets a closing piece: the city wall where the town has one (the Grey Havens' rampart,
    Fornost, Bree's hedge and gate), else a house back, a fence or a low wall; a gate or an opening only where an exit
    leads out. Count headless first, per town, the open outer sides; then build it from one closed outline per town
    (the union of its rooms) rather than per side, so it reads as a wall round the town and not a fence per cell.
  Read with FIX.54 (the sides between rooms), FIX.41 (Fornost) and FIX.38.
  **Every town's outer edge, done 2026-10-04** (headless, the look unseen): counted per town over 38 clusters of
  town rooms (tests/town_edges.gd, every room built in the window): 25 sides with no way out stood open, all a town
  room facing nobody, none between two town rooms or towards a room not of the town (Fornost 6, Tharbad 6, the Grey
  Havens 4, Valinor's boards 2, the settlement of 9548 2, Hobbiton 2, Rivendell 1, Bree 1, the village of 13228 1).
  Cause: RoomDoors.open_to_footprint() opened a street's side where it faced the part of a house's miniature footprint
  no room of it covers. A town's room now keeps its closing piece there; 0 left, asserted in town_sides_smoke. The
  piece is the town's "stone" wall (dressed stone, as every other closed town side); a fence or low wall as a kind of
  its own, and the per-town single outline wall (the union of the town's rooms, the town wall where it has one) are
  still to design.
  Open questions:
  - Where a town has no wall of its own, should its outer edge be a fence or low wall rather than the dressed stone
    wall it gets now, and the one outline round the town built before per-side pieces?
  **Decided by the user (2026-10-04, via the coordinator): "By the town's words".** Towns whose rooms name a wall,
  palisade or rampart get a continuous outline wall; the others close with house backs plus fences or low walls in the
  gaps, the fences using Y.10's natural fence kind once Map soil has it. Map Editing's queue, after FIX.64-67, the 2.1b
  redo, FIX.65 and FIX.69(a).
  **Seen 2026-10-08 (branch walls):** both lighthouses stand as tower models on their jetties
  (captures-2026-10-08/13-lighthouse-*), and inside, 1648 is a stone room walled on four sides. Every town side with
  no way out is closed (town_sides_smoke: 0 open of 37 towns), and where streets line a town's edge the pieces read
  as one wall (the Grey Havens' east side, 14-wallkit-elven-d; Fornost). Not built: the choice of piece by the
  town's words (a fence or low wall where the town names no wall); question in U.
  **Bree's edge, 2026-10-08 (the user, asked whether to build it as the text has it: "If it's not too complicated,
  do it"; branch walls).** A statement a rule reads: an area's `town_edge` (data/overlays/regions.json, Bree:
  "hedge"; OverlaySchema.FIELDS, MapOverlay.town_edge()). MapPresentation.local_boundary(): a street's side with no
  way out that looks out of the town (outer_side(): nobody across, or rooms of another area that are no town's) is
  the stated kind instead of the town's wall; it stays a hedge on raised ground (boundary()). Bree: 20 street sides
  were dressed stone, now a hedge; 7 outer sides with a door keep their wall; towards a house, a street or a green of
  Bree's own area (Slow Creek, the ponds) nothing changes. The gates needed no entry: the West Gate (117094) is
  timber by its reading already (a wall of boards with a doorway), the East Gate (120219) dressed stone. Held in
  town_sides_smoke (town_edge_checks()). Pictures: captures-2026-10-08/walls/BREE-EDGE-*.
  Not built, and why: (1) the dike: a ditch outside the hedge is a matter of the land, which wants a bake; no strip
  was faked on a cell line. (2) the gates' leaves: both hang the kit's wooden leaf; a wide double wooden gate for the
  west and an iron-barred gate for the east are models to make (no metal leaf exists; a door's leaf has no hand
  statement either). (3) the timber wall "bending out into the hedge" and the stone wall "far both north and south"
  beside the gates: the rooms beside both gates are a house and a green with a way through, so there is no closed
  side to state; (4) a long side of a hand-sized room is judged whole (local_boundary() has no `across`). (5) the
  timber wall models (origin/models) are not on main: the boards are WallPieces' built ones. The hedge is the
  country's hedge band, lower than "towering". Later, not now: Ingrove's "impenetrable wall of live wood and
  thorns", Wulfston's earthworks with stakes: the same field with another kind.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin, walls2 (branch feat/wall-pieces-2): the Grey Havens' edge answered (they wear the
elven kit's wall already, nothing changed); the check in town_low_wall_checks(). Nothing drawn changed for this record.

Updated: 2026-10-15 Europe/Berlin, night-walls (branch feat/wall-pieces): the elven low wall town edge built for
Rivendell and Valinor (section above). Look at Valinor (1792 east and south, the Shipyards of the Teleri; 1794, 1807, 1827,
1828), Rivendell's Pier on the Bruinen (7989 west and east) and the balconies over the river
(18141 to 18147 south). Question: the Grey Havens/Forlond/Harlond too, or keep their stone (they name a city wall)?
What stays open after that look: the single outline per town.

Updated: 2026-10-15 Europe/Berlin, mume-da/night-havens2: the fence town edge built for the Shire and the Old East
Road (the second-pass section). Look at Hobbiton (2427, 2428 south: the fence run in the miniature), Frogmorton (1918,
1919 south: the fence band), Stock (3023), the Stoor village (5428 to 5437) and The Castle Square (5086, still stone).
What stays open after that look: low walls for the elven towns, the single outline per town.

Updated: 2026-10-15 Europe/Berlin, mume-da/night-havens. Diagnosed, nothing changed for this record tonight (the pub's
roof is FIX.50's commit, the lighthouses' test FIX.58's). Next action: once src/shared/map/overlay_schema.gd is free, the
fence town edge as above for the Shire and the Old East Road, then look at Hobbiton (2423, 2437) and Frogmorton (1918).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.

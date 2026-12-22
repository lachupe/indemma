---
id: "FIX.296"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.296"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.296 — Rock lines along cliff edges and high hill rims (FEAT.91 follow-up)
## Goal and scope

The user, on main after FEAT.91 landed (6daf329da), verbatim: "I am still seeing a lot of rock-lines and they do not look very
much different. There are still lots of them on the edge of a cliff or high hill."

Standing rules: "no straight lines in nature" (cliffs, sides, tops and edges: nothing natural on a cell line; the land itself is the
cliff); FEAT.91's acceptance: a barrier closing a way is the land (a cut of at least a storey, water, a mass).

The rule (client side, src/runtime/rooms/room_borders.gd `rim_rule()`): where the land itself closes a side, its rim carries no line of
rocks, at most a few scattered stones off the line (BarrierRocks.rim_stones()). Where the land closes only part of a side, the
barrier (rocks, lip, cairns, a dry-stone wall nobody named) stands only on the stretches the land leaves open
(BorderSite.open_at()). A side the land leaves open keeps its barrier as before.

## Acceptance

- A closed side whose land steps by more than ACCENT_DROP (2.4) at four of its five points, read RIM_INSIDE (1.5, 3, 5) in against
  RIM_ACROSS (2.5, 5, 8) across the cell line, draws no run of rock, cairns, lip or unnamed wall; at most three low stones, 2.6-5
  in, 2.5 apart.
- Where it steps at one to three points, no run piece stands on the stretches round those points.
- A level closed side, a boulder slope the words name (scree, 15161 south), a wall the words name and every opening keep their
  barrier unchanged.
- Rule test on made-up ground: tests/rim_rule_smoke.gd (fast tier).

## Validation

- tests/rim_rule_smoke.gd; barrier_rocks_smoke, cliff_face_smoke, face_dressing_smoke, barrier_openings_smoke; quick_gate.
- Census: tools/rim_rocks_census.gd (headless, writes nothing) over 435 centres among the 3913 hill and mountain rooms.
- Captures (off screen): ../storage/tmp/rim-rocks/before/, before/barriers-hidden/ (the barrier accents hidden: attribution),
  after/.
- Needs the user's look.

## Decisions and evidence

Census before (main c4226869a), 4747 closed sides of hill and mountain rooms built; "lined": rock pieces in at least 5 of the side's
8 stretches; land class by the largest step between 1.5-5 inside and 2.5-8 across at five points:

| land | sides | lined before | lined after |
|---|---|---|---|
| face (cliff_side() true) | 1565 | 30 | 17 |
| storey (>= 4.6 at 4+ points, cliff_side false) | 248 | 184 | 13 |
| drop (> 2.4 at 4+ points, cliff_side false) | 547 | 388 | 19 |
| part (> 2.4 at 1-3 points) | 541 | 358 | 197 |
| level | 846 | 512 | 509 |

Cause: cliff_side() and build_land_border()'s drop read the step at one place, 1.5 inside against 2.5 across the cell line. The
bake's faces wander off the line, so most rims step outside that reading; cliff_side() said no, the side got its full run of rock
clusters (package 10), cairns or dry-stone wall, and on_a_face() stepped each piece in off the face, which lined them up along the
lip. Package 19's crag groups (Terrain_*) and package 8's face dressing made almost no lines (1-2 sides).

Left as it is this round (coordinator, 2026-10-25): the level sides' barriers, a full-length wandering line of clusters on a closed
side the land leaves open; the captures level-101323 and level-101724 show two for the user to say whether they want heaps there.
The remaining lined "part" sides are runs on the open stretches. The remaining storey/drop lines are mostly boulder slopes by words
and sides a way leaves by.

## Handoff / resume

Updated: 2026-10-25 (Europe/Paris)
Commit: see the branch fix/rim-rock-lines
Implemented: RoomBorders.rim_steps()/rim_rule()/named_wall(), BorderSite.open/open_at(), BarrierRocks.rim_stones(), the natural,
built and rock runs keep to the open stretches; tools/rim_rocks_census.gd; tools/world_capture.gd --hide-pieces.
Validation: see the landing report.
Next action: the user's look at ../storage/tmp/rim-rocks/after/ against before/.
Blockers / unverified: the level sides (heaps or not) are the user's call.
Proposed TODO / changelog text: Rims the land closes carry no rock line (FIX.296): lined land-closed sides 572 -> 32 in the census.

The user, 2026-10-25, on the before/after page (https://claude.ai/artifact/CLtTNoENRUr55wHCyXosWb): "Looks good". Level sides stay lines for now (package 10's no-gap rule).

## Status 2026-10-25 late: closed sides that read as open (MAPEDIT.111-117, 119)

Branch fix/closed-sides-visible (diagnosis only, no rule change yet). Probe: `tools/rim_rocks_census.gd --rooms=...` now prints each
side's terrain, boundary kind, rooms across, rim_rule() steps and the barrier batches drawn. Before captures (main 1cd21265c):
../storage/tmp/closed-sides/before/ (7013, 6983, 7649, 6973: orbit and side eyes).

Found, against the code before FIX.296 (fb9152fa6~1) and after:
- FIX.296 caused only part of it. 7649 east (across 7721 WATER, step 2.7 on a walkable slope) had 23 rock-mass pieces before and 2 rim stones after.
  7649 north lip 34 -> 19 pieces and 6973 east wall 6 -> 3 pieces lost their pieces under the "part" open-stretch filter.
- Not FIX.296: the water rooms 7013, 6983 and 6982 draw nothing on closed sides, before and after (border_place() is "" for WATER).
  6983 south, 6980 north/west and 6973 south were already cliff_side() faces before: the step is measured to the river bed or along a
  walkable slope, and the water stands over the step (the water worker's "water above the land").

Next steps:
1. A face test of steepness: the steep part of the profile, pairs with |dh|/dx >= 1, must exceed ACCENT_DROP. Use it in both
   cliff_side() and rim_rule().
2. A side beside a water room counts as closed by the land only from about two storeys measured to the bed.
3. The closed sides of water rooms toward land get BarrierRocks masses (the user at 8173: "This rock barriers! They are nice and
   should be used in some other places!") unless the words name something else.
4. rim_rule_smoke cases: water across, and a walkable 2.7 slope.
5. A census of closed sides drawing nothing or under 4.5 high, before and after.
6. After-captures at the same views.
Census for the proposal still to run: low walls 99, cairn rows 258 and lips 27 on level hill sides (FIX.296 census), which rock masses
could replace.

## Status 2026-10-26: closed sides that read as open, the fix (branch fix/closed-sides-visible)

The plan above, steps 1-6, client only (no bake):
- `RoomBorders.steep_part()`: a profile across the side read every 0.5; only stretches at least 1 unit a unit steep make the face.
  rim_steps() (rim_rule()) and cliff_side() now read that steep part, not the plain difference: a 2.7 step on a walkable slope
  (7649 east) is no face and keeps its barrier.
- `close_step()`: beside open water (WATER, RAPIDS; this room or the one across) a side is closed by the land only from two storeys
  (2 x Grid.LEVEL_HEIGHT), the step being read to the bed.
- `border_place_of()` WATER/RAPIDS -> "water", accent "rocks" (the words first): a water room's closed side toward land
  (`land_across()`) stands the FEAT.91 rock masses; between two waters nothing.
- Test: tests/rim_rule_smoke.gd (walkable slope, a 2.7 face, a storey and two storeys to a river bed, close_step_of(), the water
  border). borders_smoke's PLACE_TERRAINS has WATER and RAPIDS.

Census (tools/rim_rocks_census.gd, 490 centres, before = main's room_borders.gd with the same probe): closed sides by how they read
(barrier: 4+ border pieces; face: cliff_side() or the rim rule closes it and the step is 4.5+ at four points; face low: under 4.5;
nothing):

| rooms | sides | barrier | face | face low | nothing | reads open |
|---|---|---|---|---|---|---|
| hills and mountains, before | 3815 | 1748 | 1247 | 664 | 156 | 820 |
| hills and mountains, after | 3815 | 2364 | 1090 | 199 | 162 | 361 |
| water, before | 295 | 35 | 124 | 70 | 66 | 136 |
| water, after | 295 | 180 | 42 | 1 | 72 | 73 |

The cost, for the user's look: rock lines come back on stepped sides that are not steep. Lined sides (rock in 5 of 8 stretches),
before -> after: drop high 7 -> 180, drop low 12 -> 183, storey high 7 -> 60, storey low 7 -> 57, face 14 -> 16 (FIX.296's accepted
count was 32 on land-closed sides). Those sides step 2.4 or more over a slope gentler than 45 degrees: the user's 6973 south (3.3-3.8)
and 6981 east (4.3-4.6) are of them and were reported as open. If too many lines return, STEEP_SLOPE (1.0) is the one knob.

Rooms (probe `--rooms=`): 7013 east 0 -> 19 rocks, south 0 -> 17; 6983 south 0 -> 12; 7721 west 0 -> 9; 7649 east 2 rim stones ->
23 rocks; 7649 north lip 19 -> 34; 6973 east wall 3 -> 6, south 0 -> 41 lip.
Still drawing nothing: 6983 east and 6982 west (boundary kind "none": MapPresentation's side kind, not this rule), 6982 north,
7515 north and west (no room across: the world's land beside a river, which the boundary gives to the land so rivers are not canals;
MAPEDIT.117's square water edges are those), 7053 south. Not addressed: MAPEDIT.119 (a miniature's placement).

Level hill sides (not changed, waits for the user): this census's lined level sides by source are low walls 105, cairn rows 273,
lips 22, rocks 129. Rock masses there would be accent_at()'s "hills" default -> "rocks" (one line).

Captures (off screen, same views before and after): ../storage/tmp/closed-sides/after/ (this branch) and
after/main-same-views/ (main's room_borders.gd, same cameras); the first before/ set was taken with other orbit cameras.
Gate: tools/quick_gate.sh rim_rule_smoke borders_smoke barrier_rocks_smoke face_dressing_smoke PASSED on the Arch desktop (4735629fa).
Next action: the user's look at after/ against after/main-same-views/; the coordinator lands.

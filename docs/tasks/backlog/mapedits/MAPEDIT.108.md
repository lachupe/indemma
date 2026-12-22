---
id: "MAPEDIT.108"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.108"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.108 — The Dimrill Stair 16477: a massive waterfall, the climb up beside it on the east; waterfalls as a class

## Request

The user, 2026-10-25, verbatim:
"N N W of it should be some massive waterfall place, room 16477. And then there is also exit up and down both possible. I guess the
stair should be for example on the MAX east possible side of the room and the waterfall falling down. I.e. way up is some crazy climb
up right next to the waterwall on the eastern side of it"
"I guess we need to work on waterfalls."

| room | name | coord | terrain | exits |
|---|---|---|---|---|
| 16477 | The Dimrill Stair | 390,-151 | SHALLOW | south 16289, east 16468, up 16476 |
| 16476 | The Naragul | 390,-150 | SHALLOW | north 16475, down 16477 |

16477's words: "The roar of the Naragul making its first drop is deafening. Falling into a small moraine dammed pool, it flows more
calmly to the east. Large rocks near the pool are covered with a thick carpet of moss ...". 16476's: "Southwards the Naragul begins a
steep series of falls carrying into the dale below."

## How falls are drawn today (before this round)

- Waterfalls (src/runtime/world/waterfalls.gd): a sheet over the drawn ground's drop between two rooms (at least MIN_DROP 1.2), as wide as
  the top room's water (SHALLOW 4.2 to WATER 6.4, at most 0.8 of the side), with a little spray; where a room's overlay has a
  `waterfall`: 123 generated entries (data/overlays/readings_water.json, tools/readings_water.py from the readings' quoted rows,
  side "" tried all round) and the hand's in readings.json (the Stair Falls 116235/14975 across a corner, 7457, the Glanduin
  12354/12353 with a dark opening behind the curtain, MAPEDIT.25, and MAPEDIT.74's Waterfall Path 8469/8467, also with an
  opening). Between two rooms of the bake's water it defers to the reaches.
- WaterReaches (src/runtime/world/water_reaches.gd) draws the bake's steps (data/world/water.json: 1,067 steps, 378 falls, 580 cascades,
  109 foam): a curtain only where the step is `named` (72: a hand's fall, a room named falls/cascade/cataract, two water bodies) and
  1.2 or more, else one sheet sloping down the river. tools/water_bake.py makes the reaches and steps; bake/story.py hand_falls() keeps
  a hand's fall two reaches (HAND_FALL 1.6 apart).
- Tests: tests/waterfalls_smoke.gd (map tier), tests/waterfall_addons_smoke.gd (fast), tests/test_water_bake.py. FEAT.91 package 12
  (water edges: banks, marsh, mist) does not touch the falls.
- At 16477 nothing was drawn: 16476 and 16477 are two pools joined only by the way up and down, their water does not meet (a land
  strip between the reaches' points), so the bake made no step between them, and Waterfalls deferred to a step that does not exist.
  The way between them was a flight of steps up the face's middle. On the map 11 pairs of water rooms side by side are joined only up
  or down; 3 have no step between their reaches (16426/16444, 16473/16474, 16476/16477).
- Rooms whose words name a waterfall, cascade or cataract: 207 (WATER 48, FIELD 27, FOREST 22, SHALLOW 19, HILLS 18, MOUNTAINS 18,
  CAVERN 14, INDOORS 12, TUNNEL 8 ...); 73 more say "falls" beside water words; 65 room names say falls.

## This round (16477, and the rules it needed)

- Rule, Waterfalls.measure(): a fall between two rooms of the bake's water is the reaches' only where water.json has a step between
  their reaches (reaches_step()); else this node draws it.
- Rule, a hand's massive fall: `waterfall` may say `width` (units, the sheet's width, at most 0.8 of the side) and `along` (-0.5 the
  side's west or south end to 0.5 its east or north end: where its middle stands, the same from both rooms; hand_shift()).
- Rule, the way beside a fall (RoomLayout.fall_aside(), GroundWays.plan()'s `fall_aside`): where either room's `waterfall` names the
  side two rooms share, their way up or down stands at that side's far end from the fall (as far as the rooms allow), the east or
  north end where the fall is in the middle.
- Rule, a hand's `ways` "climb" is drawn as handholds up the rock (look "holds"), not a timber ladder (no hand climb existed before).
- Hand (data/overlays/readings.json): mume:5993490 (16477) `waterfall` north, foot, width 10, along -0.12, `ways` up "climb";
  mume:2614697 (16476) `waterfall` south, top, the same width and along, `ways` down "climb". Undo: drop both entries.
- Height (data/overlays/heights_hand.json HS.43): 16476 above 16477 by at least 8. Today 75.75 over 70.375 (5.4). 8 is the most the
  water allows without lifting the Naragul upstream: 16476 stands under 16475 (78.1) and 16477 drains east into 16468 (65.6). Needs a
  bake (not run here).
- Test: tests/waterfall_addons_smoke.gd check_massive_fall() (fast).
- Captures (off screen, shipped layers, main's land): ~/mume/storage/tmp/waterfalls/{before,after}: 16477-south, 16477-east,
  16477-eyes-north, 16289-eyes-north. Seen after: the water wall on 16477's north face west of the middle, the climb at the east end;
  the drop is still today's 5.4 until a bake takes HS.43; the face itself is the land's pale rock (snow line), not the white of chalk.
- Open: the pool's mossy rocks (the room's own dressing, by its words), the outflow east (the bake's water to 16468) and the spray's
  size for a big fall: the class below.

## Proposal: a waterfall kind (not built; the coordinator's word before rebuilding all falls)

One fall record per pair, made by the bake from the rooms (no more two systems that defer to each other):
1. Height from the rooms: the drop is the two floors' (heights.json), the fall's lip at the upper room's water level, its foot at the
   lower's; under MIN_DROP a cascade. A hand statement (`above`) raises a fall the words call great.
2. Width: the water's (the reach's width at the lip, water.json `width`), a hand's `width` over it; a curtain over a cliff, a cascade
   over a slope (the drop over the run).
3. The water wall: WaterReaches' curtain for every fall (named or not, when 3 or more high), from the lip's points, the foot sunk into
   the pool; the Waterfalls node only for falls with no water on one side (a stream's channel, a fall into a cave).
4. Spray: by the drop and the width (a 10-wide, 8-high fall throws a mist cloud over the pool, not three wisps), the readings' mist
   rooms denser; at night darker.
5. The pool: the foot's reach at least POOL_DEPTH under the lip, its bed round and deeper under the fall (the bake), foam ring.
6. Climbs beside the fall: where a way up or down joins the two rooms of a fall, it stands at the side's far end from the fall (this
   round's rule), a climb up the rock (handholds) unless the words say steps or a ladder; spray wetting the rocks beside it.
7. Behind: a hand's "opening" as today (the Glanduin, the Waterfall Path).
Cost: the bake's steps already exist (378 falls); one curtain mesh a fall in the chunk meshes, the spray a CPUParticles3D for the nearest
four. Counted: 207 rooms name a fall; 123 generated entries; 72 named steps.

## Round 2: the waterfall rework (2026-10-25, branch feat/waterfalls)

The user, verbatim, on HS.43 and the proposal above: "keep 8 units. I am more interested in getting rid of squares look and special
effects for falling, moving and crashing water." And: "Settle mapedit 25 with waterfall rework". The coordinator: the proposal
accepted (items 1-7); the work weighted toward the effects; shaders over particles, one shader kind per effect; the laptop (Mobile)
the target. Renumbered from MAPEDIT.106 (the Bear Den has 106 on origin/mapedit/bear-den-instance, 107 is the crevice walls').

Done, client (lands ahead of the bake):
- Falling (shaders/waterfall.gdshader, both the reaches' curtains and the Waterfalls node's): the lip a glassier, thicker band (a
  quarter of the drop at most, so a low fall is mostly white water), its top edge torn by noise along it (no ruled line where the
  sheet begins); streaks in wandering columns, three scales, running faster down the fall (the speed grows as the square root of
  the distance fallen); the edges broken into strands and lighter; falling water aerated (lighter than the river it leaves); the
  foot white and broken into the crash. WaterReaches' curtains: each lip point wanders out or back (LIP_WANDER 0.45), the two end
  columns spread as the water falls (FOOT_SPREAD 0.12 a unit of drop, 1.0 at most), the ends stand 0.3 of a point past the lip.
- Crashing (new shaders/water_crash.gdshader, src/runtime/world/water_crash.gd WaterCrash): one mesh per chunk (WaterReaches) or per fall
  (Waterfalls), no particles: a foam ring on the pool (flecks carried outward by a two-phase flow map, white water where the
  curtain strikes), puffs of mist faced to the camera that swell, rise and fade in a loop, as many and as large as the drop and
  width ask (strength = sqrt(drop * width) / 8, 0.25 to 1; 2 to 10 puffs), and a wide low cloud over the pool of a fall 5 high and
  6 wide or more. The cascades' feet (the steps the sheet slopes down, 0.6 or more) foam, no mist. The Waterfalls node's
  CPUParticles3D spray is gone (the crash replaces it).
- Moving (shaders/water_reach.gdshader): streaks drawn out along the reach's way and carried down it as fast as the water runs, in
  lanes that wander with the swell; white water where it runs fast; foam where running water is thin (over a bar or rock, at the
  banks of a narrows: the scene's depth under it); none on the sea or a marsh. How fast (the vertex colour's b, WaterReaches):
  RUN_BASE 0.3 for a reach with a way, more for the drop of its steps down (RUN_PER_DROP 0.12, 0.4 at most), most down a ramp of the
  sheet (RUN_PER_RAMP 0.8 a unit of ramp). (Every reach's `flow` is a unit vector, so its length said nothing of speed.)
- Behind (item 7): a hand's `behind: "opening"` on a fall of the reaches (the Glanduin's) is measured on by the Waterfalls node, which
  draws only its opening, placed REACH_BEHIND 0.3 behind the reaches' lip line (Waterfalls.lip_of()); the curtain and its crash are
  the reaches'. Before, the opening was dropped with the fall.
- data/render/warm_kinds.json: the crash shader's kind (format 63). tools/frame_cost_probe.gd: WaterReaches counts as water.

Done, bake (lands with the next trial; client parts above do not need it):
- Item 3, a curtain for every fall 3 or taller: WaterSheet.is_fall(), tools/water_bake.py sheet_beds() and tools/water_spikes.py
  is_fall(): a step across its way FALL_CURTAIN 3.0 or more is a real fall, named or not (94 on the shipped bake, 76 of them new).
  It needs the bake: on today's land the bed and banks of such a step were cut for the sloping sheet, so a curtain there leaves the
  upper sheet standing flat over land let down for the ramp (seen at 8196-8198 and 119088: slabs of water over the gorge's edge).
- Item 5, the pool let down under the fall: water_bake.plunge_pools() (from sheet_beds(), so the planes stage gets it too): round
  each real fall's foot, PLUNGE_REACH 6 points, the lower reach's bed eased down to PLUNGE_PER_DROP 0.3 of the drop under its level
  (0.4 to 2.5); only lowers, only the lower reach's points.
- HS.43 kept at 8 (the user: "keep 8 units").

Not done: item 2's width for the Waterfalls node's own falls is still the terrain's table (a reaches fall's width is its lip, the
water's own); item 6 (climbs beside a fall) covers the falls an overlay `waterfall` names (hand and readings_water.json), not the
reaches' steps with no entry.

## Status (2026-10-25, wrap-up)

- Client part done and gated: origin/feat/waterfalls-client 078430960 (ca9bb9e1d + the architecture layer), quick_gate PASSED
  (waterfall_addons, waterfalls, water_sheet, shader_warmup smokes; 14 Python modules). Lands without a bake.
- Bake part committed, not proven: origin/feat/waterfalls (b1f8d2ea1 + ab1d62582 on top of the client commits): is_fall for
  unnamed falls of 3 or more, plunge_pools(), their tests (test_water_bake PlungePool, held_over_drops, water_spikes adjusted).
- Proof bake (bake/release.sh --run --out=.../waterfalls2/trial, BAKE_JOBS 8) hung three times on this branch at the planes
  stage, "10 of 61 tiles", a forked tile process asleep on a futex, no CPU; once also without HS.43 in the working tree, so HS.43
  is not the cause. A run of another session the same evening passed the same stage (release-bake.zx9Tnt). Not diagnosed: next,
  bisect between origin/main and feat/waterfalls (the 16477 readings entries, then the water_bake changes) with a planes-stage-only
  rerun from a stage-1 snapshot; ptrace is blocked here, so no stack.
- Frame cost, Mobile at 1080p on the RTX 3060 Ti (tools/frame_cost_probe.gd, hide_water): all water at 16477 2.5 ms GPU (12 %),
  at 8196 1.2 ms (6 %); no before measured. The laptop not measured.
- Next: the bake bisect above; the Glanduin opening reads as a dark hump through a 1.6 curtain (the user's look); item 2's width and
  item 6 for the reaches' steps.

## 2026-10-25 round 3, after the user's look (client, feat/waterfalls-client)

- The user: the Glanduin's opening "looks like a dark hump" through its curtain; at 16477 "the water does not land all the way
  down, but stays about 1 room higher". Measured: 16477's sheet ended RUN inside the foot at 71.3, its pool 3 further at 67.2;
  the Glanduin's opening was a half disc 4.1 wide, 1.1 high (0.45 of a 1.6 drop), alone over the river with no rock behind it.
- Waterfalls.foot_beyond(): past RUN the foot's ground is followed on (FOOT_REACH 6) while it still falls steeply (FOOT_SLOPE 0.3,
  at least FOOT_LOWER 0.5), to the first point within FOOT_FLAT of its lowest: 16477's drop 4.7 -> 8.8, the crash on the pool.
- The opening: a cave mouth standing upright (straight sides, round top, OPENING_SHARE 0.8 of the drop, its half width
  OPENING_ASPECT 0.38 of its height over the water), and for a fall of the reaches a rough rock face behind it (face_mesh(),
  FACE_WIDTH 0.9 of the curtain, under the lip). Tests: waterfalls_smoke's made-up ramp follows to the cell's middle;
  waterfall_addons_smoke check_opening(). Pictures (off screen, shipped layers): ~/mume/storage/tmp/falls3/e/.

## 2026-10-26: the bake part merged, the planes hang found (land/trial-next-2026-10-26)

- The hang was not the waterfalls' rule but a fork after OpenMP: Arch's numpy (2.5.4) loads libgomp and sorts large arrays with an
  OpenMP team. The planes stage sorted one, then forked its tiles; a tile's own large sort (planes_faces.dilate_cells() -> np.isin ->
  np.unique -> ar.sort()) waited on a futex for the team's threads, which a fork does not copy. Seen live on a probe bake (main +
  trial + feat/waterfalls, BAKE_JOBS 12): the stage's parent 12 threads (11 OpenMP workers in futex_do_wait), the stuck child's
  Python stack (faulthandler on SIGUSR1 through a sitecustomize, no ptrace needed) in _unique1d. Data-dependent: this branch's tiles
  reached the large sort, main's did not. Repro: sort 5M ints, fork, sort in the child: hangs; OMP_NUM_THREADS=1: ends at once.
- Fix (a9babb6f9): OMP_NUM_THREADS=1 set before numpy loads in world_bake.py, planes_faces_stage.py, surface_bake.py and
  see_through.py; tests/test_bake_fork_sort.py. Three bakes since passed the planes stage (65 tiles) without a stall.
- feat/waterfalls bb43e3bf6 merged; released with the trial (curtains for every fall 3 or taller, the pool let down under it).
  Captures before/after at 8196, 119088, 16477 on the trial's picture page.

## 2026-10-26, later: the lip, the tongue and the slab at 8196 (land/trial-next-2026-10-26)

- The user on 16477, 8196 and 119088: "straight line of water abruptly ending and hanging in the air". Bake: water_bake.lip_beds()
  keeps the upper reach's bed within LIP_REACH points of a parted step's lip at LIP_UNDER (1.2) under its sheet (sheet_beds() only
  lowered, and 8197's bed kept the ramp of its old sloping sheet). Client: the reaches' curtains and the Waterfalls node's falls begin
  a tongue ROLL_BACK (1.6) back over the upper water (water_reaches.gd sheet_point()), so the water rolls over the lip.
- The user on 8196: "the water is barely visible". waterfall.gdshader: a tall fall (3 units on, all of it from 10) is whiter and
  lighter (opacity 0.92), still the muted foam grey.
- Still open at 8196: the raised sheet is 8197's reach (120.5), flat now where main's sloped into the gorge, on a one-point bank (121)
  with main's own 15-unit hollow (105) behind it, south of the cell. That is the closed-side bank of water rooms
  (claude/blank-sides-bank); 119088's upper sheets end the same way at their cells' edges. Not changed here.
- Pictures (release 6, noon, off screen): ~/mume/storage/tmp/trialland/{before,after6}/; the trial landing's page.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.

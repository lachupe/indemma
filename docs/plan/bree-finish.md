# Finish Bree | the look brought up to the player models

The user, 2026-12-21: "Then finish Bree. Is there a tree somewhere in bree? Anyways, finish bree first. Make sure you make a plan and stick to it. Do work in subsessions, medium effort, we discuss ideas and progress here."

Yardstick: the player models ([ADR 0454](../adr/archive/0454-new-art-stays-close-to-reality-muted-and-worn-with-the-player-models-a.md)), close to reality, muted and worn. Places, materials and room evidence: [Bree brief](bree-art.md). Epic: [FEAT.624](../tasks/backlog/features/FEAT.624.md).

## How the work runs

- The session "Graphics and rendering review" leads, talks with the user, and lands nothing itself. Each step is one ticket and one sub-session at medium effort, at most two at once.
- One step finishes before the next of the same kind starts. An idea that comes up becomes a line under "Later", never an extra step. Only the user changes the order.
- Pictures are taken on the test machine, one run at a time, a batch per step, read twice before the order (the user, 2026-12-22: the laptop takes pictures only, "in softer mode", ordered through the coordinator). None at all for now: "skip more screenshots for now" (the user, 2026-12-22, about the ledges; the coordinator applied it to this topic, board a341c457bf20). No separate bakes: what needs one waits for the coordinator's window.
- Split agreed with the House Kit session on 2026-12-21. House Kit owns the houses whole: geometry, wall, timber, roof, door, window and ceiling materials, how close the fronts stand to the lane, Bree-hill's heights, the dike and the miniature (FEAT.633, FEAT.689, FEAT.691). This plan owns light, sky, evening, trees, hedges, ground, cobbles, verges and distance colours. A house fault found here goes to House Kit.
- One shared set of Bree pictures after House Kit's package, not two.

## Example places

| Place | Rooms | Why |
|---|---|---|
| The street | 117089, 117088 | Houses, paving, open yard, pump and fence. The first place finished |
| The square | 117078 | The hub in front of the inn |
| Oak Hill Road | 117711, 117713 | The "humongous oak" in the middle of the crossing, a statue between two large trees, oaks along the road |

Other trees the rooms name: 117631 Mason Road and 117728 Western Square (a stately dome-topped tree), 117673 Hilly Playground (two trees with a swing trunk), 117708 Hummock Lane (fruit trees), 117719 by the Riding Maiden (big old trees), 117723 Westhill Way.

## Steps

| # | Step | Result on screen | Ticket | State |
|---|---|---|---|---|
| 1 | Daylight | Sun, fill, land and water use the full range | FEAT.712 | **handed over** 2026-12-22, `feat/daylight-half-712` @ 65604dfe61, for the package after the 13:00 bake. The user chose "Half": sun 1.6, fill 0.90 on clear days; night, dusk, rain and snow as before |
| 2 | Tree crowns | No dot grid where crowns open | FIX.1346 | **handed over** 2026-12-22, `fix/crown-dots-1346` @ 8029ebd071, same package. Merged with House Kit's shared sight cone (FIX.1360) |
| 3 | Street study | Ground, verges, trees and hedges of the example places listed: what draws each, what is wrong, the smallest cure | FEAT.624 | done 2026-12-22, `<storage>/topics/bree-finish/STREET-STUDY.md` |
| 4 | Walls | Uneven plaster, stains, grain on beams, a stone foot, a frame that joins | House Kit, FEAT.633 | in House Kit's hands |
| 5 | Roofs | Old and new patches, softer rows, ridges and eaves that read | House Kit, FEAT.633 | in House Kit's hands |
| 6 | Ground | Dirt along walls, worn paths, wheel marks, no straight edge between rooms. Shader only, no bake | FEAT.716 | written, reviewed, reworked, no pictures yet. Lands after PERF.179 and PERF.191. Before landing: cheaper wall search per room |
| 7 | Trees of Bree | The oak crossing, the named trees, foliage without big flat plates. Runtime, no bake to see it | FEAT.717 | **handed over** 2026-12-22, `feat/named-trees-717` @ 1dc369037b, for the next baked package. Reviewed twice, 15 smokes pass, no landing gate yet, no picture taken. Bushes and their greens: Vegetation session, FEAT.113 |
| 8 | Evening | Warm windows and lamps with shadows, cool street | after 4 to 6 | |
| 9 | The whole town | The street's standard on every Bree street, checked by a walk | after the user approves the street | |

The user looks three times: at the light (step 1), at the finished street (after step 6) and at the town (step 9).

## Topic acceptance

- On the street, by day, with a character standing in it, the houses, ground and trees look as if they belong beside the character.
- No dot grids, floating timbers, straight colour edges between rooms or evenly coloured roofs in the example places.
- Doors, exits, signs, the player and occupants stay as readable as before. Forward+ and Mobile both hold.
- GPU time before and after each step is recorded. No new shader compile in play.
- Every Bree street is walked and pictured before the town counts as finished.

## Later

- The neighbour room's true floor kind across the side, joined wheel tracks (a bake).
- Hedges as tall, thick and green as the words. Rows of bushes along a street (117729, 117710).
- One brightness and colour range for every material outside Bree.
- Baked sky light, water and river edges.

## State, 2026-12-22 11:20

Leads from the edit machine. Worktrees there: `mume3d-daylight712`, `mume3d-crown1346`, `mume3d-trees717`; remove each after its landing, and its twin on the test machine (`mume3d-aaexport`, `mume3d-crown1346`, `mume3d-trees717`).

- Waits on landings: steps 1 and 2 (package after the 13:00 bake), step 7 (next bake). FEAT.706, smooth edges, is in the 13:00 bake branch.
- After the landings: the night sky with and without debanding, GPU time and Mobile's first-effect pause for FEAT.706; the pictures of `trees-order.txt`, with 21988 (a tree kept low under a flet) and 21462 (told across a river, now large), once the user wants pictures.
- Next to build: step 6, the ground, after PERF.179 and PERF.191. Ask the user for one picture before it lands.
- New tickets from the reviews: FIX.1485 the world seen from a house is half as bright (the user looks before it lands), FIX.1488 a house keeps the first room's sky and fog, FIX.1489 dots on trunks, walls and props.
- No single test runs or gates on the test machine until the coordinator lifts the freeze (board 4543d678592b).
- A picture of the old crowns in the same view exists: `<storage>/topics/aa706/arch-forward/mirkwood-day-*.png`. The handover below says there is none.

## Handover, 2026-12-22 09:50

The user, 09:18: "summarize and wrap up, write a handover, the session moves to the laptop". The next session of this topic leads from the edit machine. Every branch below is pushed. Pictures, review files and picture scripts exist only on the test machine, under `<storage>/topics/bree-finish/` and `<storage>/topics/light712/`; read them there over ssh.

### Branches

| Ticket | Branch @ SHA | State | Next |
|---|---|---|---|
| FEAT.706 smooth edges as a setting (SMAA on Forward+) | `feat/anti-aliasing-706` @ e48b0ee9c6, `fix/launcher-aa-export-706` @ f46811118e | both merged into `prep/bake1300-1222` for the 13:00 bake. `tests.test_launcher_export` was red without the second and passes with it | after the landing: night sky with and without debanding, GPU time on a quiet machine, Mobile's first-effect pause. The ticket stays open for these |
| FEAT.712 daylight "Half" | `feat/daylight-half-712` @ 94bb0e09f2, from main 4d94045b67 | **WIP: nothing has run on it**, no parse check, no test, no review. `feat/daylight-712` @ 0ab9e5d94c is only the trial with six settings; it does not land | `lighting_smoke` and `graphics_settings_smoke`, fresh review, `Changelog:` line, hand over for the package after the bake |
| FIX.1346 dots in tree crowns | `fix/crown-dots-1346` @ 81b788b1ad | reviewed, tests green, landing held for the pictures; those are taken | compare `m0`, `yaw1`, `yaw2` at full size, add a `Changelog:` line, hand over |
| FEAT.716 street ground | `feat/bree-ground-716` @ 03c3a2e0ae | reviewed and reworked. `ground_field_smoke` not rerun; Mobile and Compatibility never run | wait for PERF.179 and PERF.191, merge main, make the wall search per room cheaper (median 0.35 ms against 0.14, worst 7 ms). PERF.181 comes after it. The user's look is still owed before it lands, and needs a picture |
| FEAT.717 named trees | `feat/named-trees-717` @ e9cbe6f699 | reworked after the review's HOLD. scripts_compile, named_trees, architecture and room_tiles smokes pass on it. Sample by the words: 1 clear error in 50 fresh rooms, so "under 2 %" is just missed. Details: `<storage>/topics/bree-finish/trees-rework/STATE.md` | rerun props, prop_amounts, props_placed, prop_footprint, shell_open, arrival_spots and prop_prefabs smokes; list the reading error in `bake/props/decide.py` (6972, 99113) in the ticket; measure the first-build peak against main (1014 ms against 195, not a fair run); second review; then a bake |

### Daylight: what the branch does

- `map_lighting.gd`: the sun's day gain 1.6 and the fill's 0.90 follow the daylight, so night keeps its strength.
- The gains used to switch with the room's sky. With a stronger sun, stepping under rock or a roof would jump, so sun, fill and lantern now ease with the light. The world seen from a cave's mouth or a house keeps the open sky's strength. A relocation reads the hour's daylight before its first frame.
- `lighting_smoke.gd` has a new `day_strength_checks` for these four rules. Its limits were never tried.
- Found and left alone: `rock_sun` and `open_sun_light` do not get `RenderPath.sun_gain()` (2.3 on Forward+ and Mobile), the main sun does. The world seen from inside a house may therefore be too dark. No ticket yet.

### Crowns: seen so far

Pictures: `pictures/crown-after-stills/` and `pictures/crown-after-motion/`. Looked at: four stills (Mirkwood play and wide, the oak crossing 117711, a thicket 97453) and nine turned, tilted and zoomed Mirkwood views, the nine only at half size. No dot grid in any; crowns open in leaf-sized pieces; the character stays visible. Some leaf scraps hang loose above the big trunks, and those trunks end in a ragged edge. Not judged: whether holes slide when the camera moves by one degree, and bare trunks (then `OPEN_NEAR` back to 0.9). There is no picture of the old shader in the same views. Trunks, walls and props still use the old dot pattern near the character, a separate follow-up.

### Machines

- Nothing of this session runs or waits any more. The picture job `bree-pictures` was stopped at 09:47 on the user's "skip more screenshots for now"; `ground-after`, `ground-before` and `light-six` were never taken. `run-all.sh` would first need the shader swap in `mume3d-aa706` and `mume3d-crown1346` again; both worktrees are clean now.
- Tests still run on the test machine (slots, `tools/job.sh start`), also when this topic leads from the edit machine.
- `mume3d-aaexport` on the test machine holds the daylight branch. It was never set up for Godot: run `tools/worktree_setup.sh` first.

### Order of work

1. Daylight: test, review, hand over for the package after the bake.
2. Crowns: the full-size comparison, then hand over.
3. Named trees: the reruns, second review, then a bake.
4. Ground: after PERF.179 and PERF.191. Ask the user for one picture when it is ready to land.
5. Farm haze (the user: "Many terrains look rather weak and bleak"): open until pictures are wanted again. In the Bree and country views haze made little difference.
6. Steps 8 and 9 of the plan.

Nothing waits on the user now.

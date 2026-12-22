# Finish Bree | the look brought up to the player models

The user, 2026-12-21: "Then finish Bree. Is there a tree somewhere in bree? Anyways, finish bree first. Make sure you make a plan and stick to it. Do work in subsessions, medium effort, we discuss ideas and progress here."

Yardstick: the player models ([ADR 0454](../adr/archive/0454-new-art-stays-close-to-reality-muted-and-worn-with-the-player-models-a.md)), close to reality, muted and worn. Places, materials and room evidence: [Bree brief](bree-art.md). Epic: [FEAT.624](../tasks/backlog/features/FEAT.624.md).

## How the work runs

- The session "Graphics and rendering review" leads, talks with the user, and lands nothing itself. Each step is one ticket and one sub-session at medium effort, at most two at once.
- One step finishes before the next of the same kind starts. An idea that comes up becomes a line under "Later", never an extra step. Only the user changes the order.
- Pictures go to the laptop, a batch per step, read twice before the order. No separate bakes: what needs one waits for the coordinator's window.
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
| 1 | Daylight | Sun, fill, land and water use the full range | FEAT.712 | the user chooses from `<storage>/topics/light712/choose-daylight.jpg`; medium recommended. Farm, Mirkwood and Hobbiton without haze still to take |
| 2 | Tree crowns | No dot grid where crowns open | FIX.1346 | written, reviewed, tests green, pictures ordered |
| 3 | Street study | Ground, verges, trees and hedges of the example places listed: what draws each, what is wrong, the smallest cure | FEAT.624 | done 2026-12-22, `<storage>/topics/bree-finish/STREET-STUDY.md` |
| 4 | Walls | Uneven plaster, stains, grain on beams, a stone foot, a frame that joins | House Kit, FEAT.633 | in House Kit's hands |
| 5 | Roofs | Old and new patches, softer rows, ridges and eaves that read | House Kit, FEAT.633 | in House Kit's hands |
| 6 | Ground | Dirt along walls, worn paths, wheel marks, no straight edge between rooms. Shader only, no bake | FEAT.716 | written, reviewed, reworked, pictures ordered. Lands after PERF.179 and PERF.191. Before landing: cheaper wall search per room |
| 7 | Trees of Bree | The oak crossing, the named trees, foliage without big flat plates. Runtime, no bake to see it | FEAT.717 | written, first review HOLD (fallen trees, main thread), in rework. Bushes and their greens: Vegetation session, FEAT.113 |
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

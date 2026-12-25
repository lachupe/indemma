---
id: "FEAT.717"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The named rooms, before and after from the play camera, judged by the user"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "room_materials_smoke"
deep_check: "Laptop pictures of the named rooms on Forward+ and Mobile"
implementers: ["20fc4e28-ddee-4260-b159-8c08b483f308", "3b786bc1-5468-50ca-bf93-782cf7ba770d", "Graphics"]
landed: "1dc369037b14 2026-12-23"
landed_work: "9c174d8e91db"
review: {"reviewer": "Named trees on House V, merge review 2026-12-23", "model": "sonnet", "day": "2026-12-23", "sha": "9c174d8e91", "verdict": "land", "check": ["named_trees_smoke"], "remaining": "Judges the merges with House V cb358e8e31 and Vegetation cb1609414a only, by reading; the feature was reviewed on 1dc369037b. No picture taken: 21988, 21462. Not checked: warm-up of the crown materials. bake/props/decide.py turns a row none into a tree (6972, 99113).", "source": "<storage>/topics/bree-finish/trees-bake2v-review.md", "topic": {}, "recorded_by": "20fc4e28-ddee-4260-b159-8c08b483f308", "landed": "1dc369037b14 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.717 — Trees named in a room's text get the size, place and kind the words give
## Goal and scope

The user, 2026-12-21: "Then finish Bree. Is there a tree somewhere in bree?" Step 7 of the [Bree plan](../../../plan/bree-finish.md), part of [FEAT.624](FEAT.624.md).

Today every tree a room's text names is drawn at most 5.6 m high, in a corner of the room, and its kind is drawn by lot. The oak in the middle of Oak Hill Road's crossing (117711, "A humongous oak tree stands proudly in the middle of the intersection.") is a beech in a corner by the data. The room reading's size, place and kind are stored and never read.

Outcome: a rule for every named tree in the game, seen first in Bree.

- Size from the reading: ordinary, large, massive, each clearly different beside a house.
- Kind from the words: oaks are oaks, fruit trees use the apple models.
- Place from the words: middle, either side of the road, between two trees. A plural is never one tree.
- Crowns over a street open for the camera, and the way through stays clear.

Fact and owner: `tree.named` in docs/contracts/facts.json, `src/shared/rooms/named_trees.gd` with the numbers and words in `data/props/named_trees.json`.

## Acceptance

- 117711: the oak stands in the middle and is the largest tree in Bree. The statue stands between two large trees.
- 117713: tall oaks line both sides of the road. 117631 and 117728: one stately tree. 117708: fruit trees in front of houses. 117719 and 117723: big trees over the yard and the street.
- No tree stands in a house, on a way or in a door. A tree that finds no place is reported.
- The player, exits and occupants under the crowns stay visible.

## Validation

Capture rooms: 117711 117713 117631 117728 117708 117719 117723

Count of named trees over the whole map by size, kind and place, before and after. One capture of 117631 on Trees full and light shows whether crowns have flat plates up close.

## Decisions and evidence

- Room by room, with the words and what the data holds now: `<storage>/topics/bree-finish/STREET-STUDY.md`, section 1.
- Sizes chosen (height, widest crown): small 4.0/4.6, ordinary 5.6/6.4, large 9.0/10.4, massive 13.0/15.0, never over 1.15 times the model's own height. Eaves stand at about 4.55 and a cell is 16 wide. A crown may pass a walled side by 1.0; past that it turns and shrinks, to 0.7 of its size at the least.
- Size, `where`, number and evidence are in today's overlay.var; the kind is only in the words and is read from them. No bake is needed for the drawing.
- "Behind the fences" (117723) stands inside the room along its fences: the ground behind belongs to other rooms.
- A plural without a number gives 2 to 3 trees, a row 4 (large, massive) or up to 6; in a room where the wood already grows trees the named one stays one.

Whole map, 5274 rooms with a named tree, tools/props_placed_dump.gd on the base 9bb3d5e71c and on the branch:

| | before | after |
|---|---|---|
| asked / placed / not placed | 5618 / 5457 / 161 | 6503 / 6311 / 192 |
| rooms whose tree finds no place at all | 34 | 8 |
| rooms with 2 / 3 / 4 or more trees standing | 80 / 37 / 21 | 169 / 236 / 99 |
| drawn under 4.8 / 4.8 to 7 / 7 to 10.4 / over 10.4 high | 2299 / 3158 / 0 / 0 | 963 / 2189 / 2730 / 429 |
| median height: small, no size, large, massive | 5.6 each | 4.0, 5.6, 9.0, 13.0 |
| trees within 4 of the middle | 0 | 415 |
| words say only oak: drawn as oak / other | 237 / 315 | 559 / 10 |
| words say apple, pear or fruit: orchard model / other | 0 / 101 | 109 / 5 |

## Handoff / resume

Updated: 2026-12-22, Europe/Berlin
Commit: cc7c27dc60fc9598c4ca4e80083bf15134be6f70 on origin/feat/named-trees-717, base 9bb3d5e71c
Implemented: the rule, its test tests/named_trees_smoke.gd, the bake's twin in bake/room_tiles/room_emit.gd
Checked: named_trees, room_tiles, props, prop_amounts, foliage_clear_rules, prop_footprint, meshy_looks, shell_open, arrival_spots and scripts_compile smokes pass. The last five but scripts_compile ran before the final small change to what stands between two trees. No gate, no bake, no picture.
Main thread, 880 rooms on a loaded machine: slot search per tree median 0.07 ms, p99 1.5 ms, worst 7.3 ms; reading the words median 0.4 ms, p95 1.2 ms, worst 10.8 ms. It runs inside the room's prop step on the main thread.
Next bake: step 8t re-emits the prop poses and stores the new places; until then a pose that no longer fits is searched when the room is built.
Next action: pictures by `<storage>/topics/bree-finish/trees-order.txt` (ready, not sent), judged before any landing
Blockers / unverified: the look, Trees light, graphics cost of about 850 more and larger trees, crowns with the dot grid of FIX.1346. A rope or a hanged body that hangs on a wall (116739, 111283) is not tied to its two trees. Trees do not know feat/house-cities-1221's closer fronts yet beyond the room's drawn size and alley plots.

## Handover 2026-12-22

Reworked after the HOLD: feat/named-trees-717 @ e9cbe6f699. Four smokes pass on it, seven to rerun, second review owed. Reading error in bake/props/decide.py (6972, 99113) open. State: <storage>/topics/bree-finish/trees-rework/STATE.md. The count table and Handoff above are of the first round.

## Independent review 2026-12-22 · 1dc369037b · Named trees review 2 2026-12-22

- reviewer: Named trees review 2 2026-12-22
- model: opus
- day: 2026-12-22
- sha: 1dc369037b
- verdict: land
- check: named_trees_smoke
- remaining: The look: no picture taken. 21988, 21462. bake/props/decide.py turns a row none into a tree (6972, 99113).
- source: <storage>/topics/bree-finish/trees-review-2.md
- recorded_by: 20fc4e28-ddee-4260-b159-8c08b483f308

## Independent review 2026-12-22 · 676f2931cb84 · Named trees with the bake cuts, merge review 2026-12-22

- reviewer: Named trees with the bake cuts, merge review 2026-12-22
- model: sonnet
- day: 2026-12-22
- sha: 676f2931cb84
- verdict: land
- check: named_trees_smoke
- remaining: Judges the merge with perf/bake-cuts-2200-1222 only, by reading. scripts_compile_smoke and named_trees_smoke NOT yet run on this commit (Godot freeze on arch). The look: no picture taken. 21988, 21462. bake/props/decide.py turns a row none into a tree (6972, 99113).
- source: <storage>/topics/bree-finish/trees-merge-cuts-review.md
- recorded_by: 20fc4e28-ddee-4260-b159-8c08b483f308

## Independent review 2026-12-23 · d34f7258e5 · Named trees on bake2, merge review 2026-12-23

- reviewer: Named trees on bake2, merge review 2026-12-23
- model: sonnet
- day: 2026-12-23
- sha: d34f7258e5
- verdict: land
- check: named_trees_smoke
- remaining: Judges the merges with House B, Vegetation and prep/bake2b-1223 only, by reading; the feature was reviewed on 1dc369037b. No picture taken: 21988, 21462. Not checked: warm-up of the crown materials. bake/props/decide.py turns a row none into a tree (6972, 99113).
- source: <storage>/topics/bree-finish/trees-bake2-review.md
- recorded_by: 20fc4e28-ddee-4260-b159-8c08b483f308

## Independent review 2026-12-23 · 9c174d8e91 · Named trees on House V, merge review 2026-12-23

- reviewer: Named trees on House V, merge review 2026-12-23
- model: sonnet
- day: 2026-12-23
- sha: 9c174d8e91
- verdict: land
- check: named_trees_smoke
- remaining: Judges the merges with House V cb358e8e31 and Vegetation cb1609414a only, by reading; the feature was reviewed on 1dc369037b. No picture taken: 21988, 21462. Not checked: warm-up of the crown materials. bake/props/decide.py turns a row none into a tree (6972, 99113).
- source: <storage>/topics/bree-finish/trees-bake2v-review.md
- recorded_by: 20fc4e28-ddee-4260-b159-8c08b483f308

## Landed 2026-12-23

On main with bake2, be9342e04f. No picture yet; the user allowed one small Bree set on 2026-12-23 (street, square, oak crossing, by day and at dusk). Open faults: FIX.1546. The worktree on the test machine is removed.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

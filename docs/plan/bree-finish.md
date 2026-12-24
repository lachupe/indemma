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
| 1 | Daylight | Sun, fill, land and water use the full range | FEAT.712 | **landed** 2026-12-22, not verified by eye. The user chose "Half": sun 1.6, fill 0.90 on clear days; night, dusk, rain and snow as before |
| 2 | Tree crowns | No dot grid where crowns open | FIX.1346 | **landed** 2026-12-23, not verified by eye. Merged with House Kit's shared sight cone (FIX.1360) |
| 3 | Street study | Ground, verges, trees and hedges of the example places listed: what draws each, what is wrong, the smallest cure | FEAT.624 | done 2026-12-22, `<storage>/topics/bree-finish/STREET-STUDY.md` |
| 4 | Walls | Uneven plaster, stains, grain on beams, a stone foot, a frame that joins | House Kit, FEAT.633 | in House Kit's hands |
| 5 | Roofs | Old and new patches, softer rows, ridges and eaves that read | House Kit, FEAT.633 | in House Kit's hands |
| 6 | Ground | Dirt along walls, worn paths, wheel marks, no straight edge between rooms. Shader only, no bake | FEAT.716 | **landed** 2026-12-24 on the user's "sure, land" |
| 7 | Trees of Bree | The oak crossing, the named trees, foliage without big flat plates. Runtime, no bake to see it | FEAT.717 | **handed over**, `feat/named-trees-717-bake2v` @ 9c174d8e91, in package `bake2`, not landed on 2026-12-23 09:05. No picture taken. Bushes and their greens: Vegetation session, FEAT.113 |
| 8 | Evening | Warm windows and lamps, cool street | FEAT.749 | windows by floor, use and hour: user "I do not see any difference, really. Land it" (2026-12-24), handed over @ bf5722229a. Door light and the lamp shadow trial not started: wait for the user, and must be visible at a glance |
| 9 | The whole town | The street's standard on every Bree street, checked by a walk | | **postponed** by the user, 2026-12-24: "Ow, step 9 seems like something we will postpone for now." Not started again without the user's word |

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

## State, 2026-12-24 09:40

This replaces the ticket states of the handover below where they differ. Session "Graphics" on the test machine leads.

- Landed: FEAT.716 ground, FEAT.626 calmer atlas grass.
- Handed over, no bake: FIX.1554 plant colours @ b7b687a136 (gate passed on arch), FEAT.749 evening windows @ bf5722229a.
- In the coming bake (`merge/next-bake-1224-housekit`): FIX.1591 road into Bree, FIX.1567 land over floors, FIX.1602 regions of 78 rooms.
- For the bake after it: FIX.1546 named trees @ 520f12416b, BAKE.186 atlas roads and marsh @ e85c5c84b8.
- The user, 2026-12-24: spend less, finish what is in hand, start no new tickets.
- Next, proposed: once House Kit's houses and the coming bake are on main, one set of day pictures of the finished street with a character in it, for the look the user is owed after step 6. The largest visible gap there decides the next step.

## Handover, 2026-12-24, late evening

This replaces the state of the evening and the handover of 2026-12-23 (both in this file's history on `ledger`). Everything is committed
and pushed, no worker runs. The user asked whether this session can move to another agent. Read `AGENTS.md` first.

### The order of work

Bree ends for now with the user's look at the street, the square and the oak crossing, and the cure of the largest fault seen there: the
thatch roofs (the user, 2026-12-24: "Yes, align with house kit session"; of the flat preview: "Looks good"). Step 9 is postponed; not again
without the user's word. After Bree: gate posts and beams and the limbs (FEAT.660), then the next place after House kit's order.

### Where each ticket stands

| Ticket | Branch @ SHA, worktree | State | Next |
|---|---|---|---|
| FIX.1467, FIX.1607 turf roofs, exit lines | landed | done | - |
| FIX.1554 plant colours | landed 2026-12-24 | done | remove worktree `mume3d-plants1554` |
| FEAT.749 evening windows | landed 2026-12-24 | open | door light and the lamp-shadow trial wait for the user's word; remove worktree `mume3d-land1567` |
| FEAT.767 thatch roofs | `feat/thatch-roofs-767-1224` @ 8af4df4f59, `mume3d-thatch767` | base is `land/housekit-1224` (tonight's bake). First version cost about 1 ms of GPU time a frame (1.15 to 2.14 ms), so a cheaper one was written; its measurement is queued | see "The roofs" |
| FEAT.761 floor of the webbed tunnels | `feat/webbed-floor-761-1224` @ a52a8f2134, `mume3d-floor761` | built, mountain pack in the store, not reviewed, not seen in the game | packs on the rented machine, pictures of 106309, 106311, 106510 and 106596; **the user sees 106309 before and after before it lands**; review; gate |
| FIX.1470 speckled wall pictures | `fix/mural-mipmaps-1470-1224` @ ea09d152e9, `mume3d-murals1470` | reviewed: land with the pack. Bake pushed another murals pack for tonight | after tonight's landing: merge main, `tools/store.sh pull`, `tools/texture_imports.py fix`, push the pack again, landing gate |
| FIX.1632 modelled field wall | `fix/tharbad-walls-1632-1224` @ 46719ffb14, `mume3d-roadbree` | House kit's Tharbad walls merged; no passing Python run, no gate, no picture; fixes after the third review not judged again. For the bake after tonight's | packs on the rented machine; Python tests; gate; pictures; House kit's yard wall of block E; take over the props pack with House kit's two thrones (FIX.1369); final SHA to Bake |
| FIX.1546, BAKE.186 | 520f12416b, e85c5c84b8 | for a coming bake | Bake holds them |
| FEAT.660 limbs, gate posts and beams | none | limb models in `<storage>/topics/untextured-models-1224/limb/` | after the wall |
| FIX.1538 Harry's Manor | in v0.3.1 | done | the user's look |

### The roofs

- Measurement: the newest folder `<storage>/rented/results/shots-thatch-cost-767-1224-*`, files `cost-laptop.log` and `cost-full.log`. The one
  of 21:38 is the first version. If the connection dropped: `rented.sh fetch RUN`. In the log `alt_shader` is the OLD look and `saved_gpu` is
  what the new one costs; use only pairs with a steady `base_gpu`. The same run writes pictures (`shots-laptop`, `shots-full`).
- If it still costs clearly more: cut the noise calls further, before anything else.
- Then: main after tonight's bake merged in; pictures of 11009 before and after (House kit: the farms' roofs must not change, the user called
  them "amazing"); smoke `house_roof_detail_smoke`; a review of the new SHA (the first review judged b2fc10b06d, `<storage>/topics/thatch-767/review.md`);
  landing gate; PLEASE LAND.
- `shots/thatch-cost-767-1224` is a throwaway branch: delete it afterwards.
- Offered to the user, not answered: visible rows on the brown shingle roofs too.

### Waiting for others

- Bake was asked to load the packs of 46719ffb14, a52a8f2134 and ea09d152e9 on the rented machine after tonight's bake (`packs.sh`; the
  coordinator approved Bake for it). FIX.1470 gets a new pack anyway.
- House kit was told how to put its thrones on top of the props pack 9b82740c551c and to send its new sha.

### Seen in Bree by day, not yet worked on

Pictures: `<storage>/rented/results/shots-bree-day-1224-1224-184006-1541829/`. Flat leaves of the trees (Vegetation, FEAT.321); cobbles that end in a
blur and yards almost without grass; ground-floor windows without bars at dusk; a dark blue strip under a stable roof at 117089; flat brown
boards beside the doors at the oak crossing; empty streets.

### Rules in force tonight

- Tokens are low (the user): workers on Sonnet or Haiku, supervise yourself, no Opus or Fable workers.
- Arch: no Godot, test, capture or import until tonight's bake has landed; everything goes to the rented machine. Only pictures the work needs.

## Handover, 2026-12-23 09:05

The user, 2026-12-23: "Write a handover, lets move you to the old agent". This replaces the handover of 2026-12-22; that text is in this file's history on `ledger`. Everything is pushed, no worker or test of this session runs, and nothing waits on the user.

### Where each ticket stands

| Ticket | Branch @ SHA | State | Next |
|---|---|---|---|
| FEAT.712 daylight "Half" | landed 2026-12-22 23:32 (`efd2add370`) | live, not verified by eye | look at the dusk ramp, cloud at noon, prop shadows on rock at a cave mouth |
| FIX.1346 tree crowns | landed 2026-12-23 00:28 (`17f1d8cc8e`) | live, not verified by eye | look during a climb and on Mobile; do holes slide when the camera moves by one degree |
| FEAT.717 named trees | `feat/named-trees-717-bake2v` @ 9c174d8e91dbca1c33c0a26c19bdf20b1d9bad96 | in package `bake2`, **not landed**. Fresh merge review LAND, recorded on this SHA. Older branches `feat/named-trees-717`, `-717-cuts`, `-717-bake2` are superseded | see "The bake" |
| FEAT.716 street ground | `feat/bree-ground-716` @ 03c3a2e0ae, worktree `mume3d-ground716` on the test machine | reviewed and reworked, not ready | see "The ground" |
| FEAT.706 smooth edges | landed | open for three checks | night sky with and without debanding, GPU time per choice on a quiet machine, Mobile's first-effect pause |

`feat/daylight-712` @ 0ab9e5d94c is the trial with six settings. It must not land.

### The bake

- `bake2` is the coordinator's package. It holds FEAT.717, House Kit's and Vegetation's work, PERF.179 and PERF.191. Log on the test machine: `<storage>/jobs/package-bake2.log`, status beside it.
- 05:44 failed after the bake: `elven_lids_map_smoke` (8015, 8056), `room_windows_smoke` (117677, 117725, 1699), `test_door_fit` (11555, 4811). 07:21 failed in preflight: `test_house_drawers_ratchet` (17260, 103023). Restarted about 09:01 and running at 09:03. No tree check was among the failures; their causes were not traced here.
- On 9c174d8e91: scripts_compile, named_trees, room_tiles, props and architecture smokes pass. The full landing gate was never run on the branch alone; the package's gate covers it.
- If a red belongs to the trees: fix on the branch, fresh review of the new SHA, PLEASE LAND with `--request`.
- If the trees are dropped: merge new main, rerun those five smokes, hand over for the next bake.
- When it lands: check that 9c174d8e91 is an ancestor of origin/main and that the record says landed; remove `mume3d-trees717` on both machines with `tools/worktree_remove.py`; three lines to the user. The twin on the test machine has untracked `data/world/ledges.json` and `ledges.var` from 2026-12-22 21:36, not made by this session: look before removing.

### The ground

After PERF.179 and PERF.191 are on main: merge main (conflict in `room_attach.gd`), make the wall search per room cheaper (median 0.35 ms against 0.14, worst 7 ms), rerun `ground_field_smoke`, run Mobile and Compatibility for the first time, fresh review. PERF.181 comes after it. The user's look is owed before it lands and needs one picture: ask for it.

### Open, small

- FEAT.717: no picture was ever taken. Judge 21988 (kept low under the flet 22031) and 21462 (told across a river, now large). `bake/props/decide.py` turns a "none" into a tree in 6972 and 99113. Warm-up of the crown materials is not measured.
- FIX.1485 the world seen from a house is half as bright (the user looks before it lands), FIX.1488 a house keeps the first room's sky and fog, FIX.1489 dots on trunks, walls and props.
- Farm haze stays open until pictures are wanted. In the Bree and country views it made little difference.

### What the user has said

- "skip more screenshots for now" (2026-12-22). Not withdrawn: no pictures until the user wants them.
- Relayed by the coordinator on the board, not said here: after the bake land the pending work without a bake, finish pending work and prepare the next bake; start nothing new.

### Files

- Edit machine, `<storage>/topics/bree-finish/`: `trees-bake2v-review.md` (the current review), the earlier tree reviews.
- Test machine, same folder: `STREET-STUDY.md`, `ground-review.md`, `crown-review.md`, `trees-rework/` (logs, `STATE.md`), `pictures/`, and the picture orders `trees-order.txt`, `ground-order.txt`, `crown-order.txt`. Old crowns in the same view: `<storage>/topics/aa706/arch-forward/mirkwood-day-*.png`.

### Order of work

1. `bake2` with the named trees: listen on the board, clean up after the landing.
2. The ground, FEAT.716.
3. Pictures and looks owed above, once the user wants pictures.
4. Steps 8 and 9 of the plan.

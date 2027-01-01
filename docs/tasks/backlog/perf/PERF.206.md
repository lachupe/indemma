---
id: "PERF.206"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Claude fixer PERF.206"
verification: {"scenario": "Standing at 8778 and 6321 the frame is settled within seconds after arriving, and a settled frame does no work whose inputs have not changed"}
topic_plan: "self"
fast_check: "a smoke that counts the standing work of a settled view with unchanged inputs, red on the old behaviour"
deep_check: "a drawn run at 8778 and 6321 from arrival to reach_settled, before and after, asked of Performance"
worker_size: "large"
implementers: ["58288bfa-2776-45f4-940f-1e243f4ae67f", "600aa1f2-7b96-4f46-aa5f-1519bc1db401", "Claude fixer PERF.206", "c3671c16-dc70-4a93-868a-4d7f3e694d21", "worker-fixer-PERF.206-202bb698", "worker-fixer-PERF.206-3ec33f88", "worker-fixer-PERF.206-ed06f680"]
stage: "in-progress"
branch: "perf/206-forest-standing"
worktree: "mume3d-roomring"
assignment: {"session": "worker-fixer-PERF.206-202bb698", "name": "Claude fixer PERF.206", "machine": "archalpha", "worktree": "mume3d-roomring", "branch": "perf/206-forest-standing", "started": "2026-12-23T10:20:35Z"}
---

# PERF.206 — The forest's standing frame: 26 to 37 ms while the graphics card needs 7 to 10
## Goal and scope

Request: the user, 2026-12-22: "I am more interested in runtime speed, ram usually is ok". Filed from the drawn walk of that day (Evidence below).
Outcome: a settled frame within seconds after arriving, and no work in a standing frame whose inputs have not changed. Not here: long step frames (PERF.205).
Depends on: none; PERF.205 works beside it.
Constraints: no new time limit and no slower update as the answer; commands and text come first in every frame (ADR 0463); the room you stand in first, then outward (ADR 0476).

Fact and owner: none found for reach_preload.gd or dial_follow.gd (`tools/facts.py who`).

## Acceptance

- In a drawn run at 8778 and 6321 the frame is settled within seconds after arriving; the run reports arrival and settled apart.
- In a settled view with unchanged inputs, the words, held sizes and rank counts are not worked out again.
- The same rooms, words and sizes are drawn as before, and steps are no slower.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Evidence, 2026-12-22

From the drawn walk and the pixels probe of 2026-12-22, desktop card, Full. Standing in the forest (6321 and on): median frame 26.1 / 36.9 / 36.3 / 28.6 ms, main thread held 18.5 to 25.3 ms, GPU 7.3 to 10.8 ms. Standing in Bree: 6.0 to 13.7 ms. Main-thread scopes of the forest leg, ms (main cold, main warm): explorer.dial 1393 / 1826, land 941 / 1323, fill.ladder 658 / 906, crowd 698 / 891, fill.ahead 640 / 728, fill.warm 431 / 534. explorer.dial runs every frame (map_explorer.gd, dial.follow) and is the largest. A lead: at Old Forest Road 8778 the frame fell by itself from about 30 to 13 ms and the GPU from 11 to 7 ms, in the middle of the probe's hide_trees row, minutes after arriving; 3 draws and 246 triangles went with it (<storage>/perf/window-1222/pixels/godot.log). Something runs on after arrival, on both sides, and then ends. Find it first. Goal: a settled frame within seconds after arriving, and no work in a standing frame whose inputs have not changed.

## Which run counts, 2026-12-22

Two C++ builds ran beside the walk from 07:16 to 07:26: the undisturbed run is main cold. Standing in the forest: 26.1 ms a frame, main thread held 18.5 ms, GPU 7.3 ms. Standing in Bree 6.0 ms, in the start halls 8.0 ms. The 36 to 37 ms come from the disturbed runs.

## Findings and design, 2026-12-22 (fixer, before review)

By reading only: the code at 4d94045b67, the pixels log and the walk's main-cold / main-warm logs of 2026-12-22. Nothing was run for this note. "Inferred" marks what no log shows directly. **1. What ended at 8778.** Not a class the probe hid: all rows after `hide_trees` stay fast with the trees back. Base frame 29 to 32 ms before, 13 to 16 ms after. The end falls about 1.9 s into the 3 s sample (62 slow and 80 fast frames fit its n=142, median and 90th percentile), so about 30 s after the first row, not minutes. - Main thread, inferred, strong: rooms built ahead (`ReachPreload` > `RoomLadder.step_background`, scope `fill.ahead`). Offline, `FrameBudget.paced_slice()` gives a standing player the whole `SLICE_CAP_USEC`, 12 ms a frame; `frame_mode()` calls it FILLING while `ahead_waiting()`. It ends when the list is empty. The walk agrees: main thread held 18.5 ms = 12 + 6.5. Online and quiet the ceiling is 15 ms (`PlayPacing.STILL_USEC`), less where the frame cap leaves less. - Started by arriving (`follow_reach` searches again when the room changes), for 10 s of walking at 4 steps a second = 40 steps. The probe does not start it, and does not wait for it: `HeadlessWorld.busy()` never asks `reach_settled()`. So the ticket's "standing" 26 ms, a 3 s stay right after `until_quiet`, was very likely measured inside this work, and so were the slow 8778 rows. Settled 8778 is about 13 ms. - Not the land bake: this run had land detail off and printed no LandBake line. - GPU 11 to 7 ms, cause open. The three draws (246 triangles, in the main viewport) are not named by the log and need not be the cause. Two candidates: uploads of the rooms being built, or a lower GPU clock while the card waits for the main thread. For either: GPU spreads 9.9 to 12.1 ms before and holds 6.81 to 6.84 after. gpu.csv has no clock for this card. **2. Every frame of a settled view.** The SCOPE sums cover arriving, walking, settling, the 3 s stay and 120 more frames, so no per-frame standing value can be read from them. Long frames of the leg show `explorer.dial` at 0.8 to 1.1 ms on some and 5.6 to 6.2 ms on others; inferred: the high ones are recounts. | Scope | Standing work | Inputs | Skip while they stand still | |---|---|---|---| | explorer.dial, `LabelKinds.declutter` | shapes every word's text (`get_multiline_string_size`), sorts, tests overlaps pairwise | camera, focus, word set, text, places, viewport, settings | yes once `easing` is false; text size kept per label until its text or font changes | | explorer.dial, `hold_landmarks`, `hold_thinned`, `hold_structures` | walk all views and each thinned holder | dial, focus, zoom, camera, views, spaces | yes, by one key; new views dirty it | | explorer.dial, recount | already skipped when still; walking, any change of `revision` or room count, or 3 units, recounts ALL rooms (3687 batches in this leg) | as above | count only rooms that came in; all only for move or zoom band | | bodies.steady_label | every visible label works out its scale | camera, own place, parent scale, kind settings, crowding | yes, same key as the words | | fill.ladder, fill.ahead, fill.warm | building for steps to come | the reach plan, plans, files in flight | end by themselves; cost is design 1 | | crowd | returns early when nothing waits (`_unbodied`, `_ground_version`) | crowd, ground version | already; its sum is the walk (PERF.205) | | land | ring-0 tiles, way holes key, detail key string, uniforms compared | camera point, views, policy | partly; standing cost not split in the logs | **3. Design, largest first** (gains are estimates) 1. *Do not build rooms on the main thread that no near step can show.* About 12 ms a frame for some 30 s after every arrival at 8778. Keep whole room views ahead only for the critical rooms (`CRITICAL_STEPS` = 4), the typed line and entry views. For the rest of the 40 steps keep what workers make (plans) and the model reads; the nodes are built when a step makes the room critical. No new limit, no smaller slice, no slower update: work whose result is mostly thrown away is not done. Open: how many rooms this drops, whether plans alone may be held without a view, and whether a run of more than 4 steps gets later rooms. If the per-room cost is the real cause, lowering that comes first. 2. *Words and held sizes keyed on their inputs* (table rows 1, 2, 4). Under 1 to 1.5 ms a standing frame. 3. *Recount only the rooms that came in.* Up to about 5 ms on step frames; nothing when standing. 4. *`busy()` in the probes also waits for `reach_settled()`*, with arrival and settled reported apart. No gain for the player; without it no standing number is right. What is left of a settled forest frame (about 13 ms at 8778 at 1920x1080, GPU 6.8 ms) is not explained by the logs. **4. The run to ask for** (one slot job, stops at the first error): 8778 from arrival until `reach_settled()` plus 10 s; per frame the owners, `reach_facts()`, GPU ms and GPU clock; the names of visible geometry that goes at the end; the same once with `INDEMMA_REACH=off`. Off with a fast frame from the start confirms 1. A settled split of `explorer.dial` settles 2.

## Design after review, 2026-12-22

Replaces the design and corrects the findings of the section above, after a fresh Opus review of 2026-12-22 (28 findings: <storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206/review.md). Still by reading only. **Corrections.** (1) "Held 18.5 = 12 + 6.5" was no confirmation: `perf_tour` takes held over the walk and the stay together. Of the ticket's forest numbers only stay_median 26.1 ms and GPU 7.31 ms are the stay. (2) The walk had land detail high and baked land in that leg; 8778 had it off. They are two cases, and 6321's 26 ms may hold LandBake. (3) Look-ahead building stays the best candidate at 8778, not proved: any job that fills the shared 12 ms slice gives the same number. In the walk's forest leg the rivals are too small, and fill.warm follows the same look-ahead list. (4) Uploads fit the GPU's 4 ms better than a dropping clock (inferred). The three draws stay unnamed; they cast no shadow and are not the hidden rooms built ahead. (5) Online the frame cap limits the slice, so a player gains less than the probe's 16 ms. **Design, largest first** 1. *Whole rooms ahead only where a near step shows them*: every room the WINDOW would show from any room within `CRITICAL_STEPS`, less those standing, plus the typed line and entry views. Four steps of the body, as first written, was wrong: those rooms already stand, the next step shows the window's new edge. At most about 336 cells instead of about 1800 rooms (both estimates). Beyond that only model reads, which need no view; plans cannot be held without one. Rooms of other frames and storeys within `CROSS_STEPS` need their own decision. Price: a run of more than 4 steps relies on the set moving along, so step times before and after decide this item. 2. *Words and held sizes worked out only when an input changed.* Mark dirty where the inputs are written, not by a camera key: the words rescale after `declutter`, so a camera key freezes the layout of the frame before. Also inputs: visibility and HUD cover of each word, viewport height, `holds_here()`, kinds and sizes, marks set after the view arrives, STRUCTURE_META. `frame()` and `dial_frame()` are skipped together or not at all. Smoke to write first: the camera stops, the words end where a full pass puts them. 3. *Rank counts dirty per room in `DialRanks.keep()`*. Gains only while rooms wake and the figure stands; a walked step still recounts all every 3 units. 4. *Probes wait for `reach_settled()`, KitLoad and LandBake* and report arriving and settled apart. Items 2 and 3 together: under 1.5 ms. The rest of the settled 13 ms is unexplained until the run. **The run.** tools/zz_standing_probe.gd (untracked, never run): 8778 land off, 6321 land high, 8778 land off with the look-ahead off; per second the jobs waiting, per phase the scopes, the visible pieces that go, a GPU clock log beside it. Look-ahead off also stops route reads, spaces and surround ahead, so the scopes must tell them apart. Step times are not in it: they come from the walk probe, before and after item 1.

## The drawn run confirms it, 2026-12-22

Confirmed. RTX 3060 Ti, 1920x1080, Full, Forward+, main 4d94045b67, one drawn run at 09:44 to 09:56 beside 1 or 2 other Godots (load 6 to 9). Medians, look-ahead on or off: | Stop | while it builds ahead: frame / held / GPU ms | settled: frame / held / GPU ms | settled after | |---|---|---|---| | 8778, on | 27.7 / 18.0 / 10.2 | 13.8 / 7.9 / 6.9 | 63 s | | 8778, off | 15.9 / 7.8 / 7.3 | 13.4 / 7.0 / 6.9 | 3 s | | 6321, on, land high | 40.6 / 26.5 / 15.2 | 19.7 / 10.3 / 10.8 | 71 s | The same view with the same 277 draws: the difference is the building ahead (1793 rooms listed, 1363 built in 60 s), on the main thread and on the graphics card. No drawn thing vanished or came, so the three draws of the older log are not part of it. Second: explorer.dial costs 0.9 to 2.3 ms in every settled frame, the largest scope left; its timed parts are declutter 0.25 to 1.2 ms, hold_thinned 0.16. Third, open: the first 27 s after the load at 8778 ran at 150 ms a frame with fill.room_tiles 77 ms a frame. Does a player see that, or does the loading curtain hide it? crowd at 6321 while building ahead (5.9 ms a frame) is PERF.205's, without its fix here. Evidence: <storage>/perf/pauses-1222/standing-206.

## Built, under a HOLD, 2026-12-22

Branch perf/206-forest-standing @ 78cf744fa4, not pushed, not ready to land. Only the rooms a near step shows are built ahead. The ladder takes the next room while the frame's slice lasts (one a frame before). Smoke counts, one run each (commit 'Entries and surrounds are planned only from the search of the room the body is in'): held ahead after arriving 1154 to 160 (8778), 1320 to 252 (6321); in Bree 311 to 337, no gain there; a settled walk at 4 steps a second 0 rooms not ready, as before. Worse: a typed run at 8.6 steps a second after a settled stay, 89 and 85 rooms not ready over 24 steps, before 0. The brief asks for no more than today, so this needs a decision. Opus review of the code: HOLD (<storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206/review-code.md). Open: (1) on a typed walk with a budget of 1000 rooms the room stepped into was not built in 0 to 4 of 40 steps, old code 0 in one run; the tip lets a full resting pool drop rooms no near step shows first, a suspected cause, NOT RUN; (2) the drawn run after the change; (3) step times: medians 8.4 to 11.3 ms against 8.3 in one old run, on a loaded machine; (4) reach_near, reach_preload, instance_cache and plans_late to run on the tip; (5) a second look by the reviewer. reach_preload_smoke has other reds that the old code has too. Acceptance line 2 (words, held sizes, rank counts) moves to PERF.208. fill.room_tiles, by reading: the 90 ms slice runs only until the start has settled; login waits for that step (host_world_ready), so nobody meets it in play; at the start and offline the picture is choppy behind the loading line. No ticket: FEAT.664 chose it. No tests until the freeze ends (bake1300).

## Second round, written in the freeze, 2026-12-22

Tip 412b1876ba, NOT COMPILED, NOT RUN, not pushed. Cause of the rooms stepped into that were not built (reach_preload_smoke, walk), by reading: at step 26 the exit 3188 to 3191 jumps 32 cells, so 3191 and 17374 lay outside the window, and the look-ahead waited until the window's queue was empty; 17344 and 17351 were probably inside the window but late in its queue. Change: the rooms stepped into next go first, in walking order; the window takes over a room begun ahead; a full resting pool keeps near rooms; faster than 4 steps a second the steps in the walk's direction count as near as far as one second reaches, at most 12; a cache entry let go replans only when it held planned rooms or a room had been passed over. A typed line was already planned whole with its window edges, so the 89 and 85 late rooms of the typed run at 8.6 steps a second included that; whether the new order lowers them is to be measured, the smoke now also prints how many cells away the nearest one is. Four Opus looks (review-code.md, -2, -3, -4 in <storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206): last verdict HOLD at 5fad382849 on one point, answered at the tip, not looked at again. Open decision: ADR 0476 rule 4 says rooms ahead of the walk stay behind the window's rooms; this narrows it and needs an ADR with its source. Reds of reach_preload_smoke that main has too: FIX.1497. Next: one slot job (reach_near, reach_preload, room_ladder, plans_late, instance_cache, kit_warmer, frame_state, window_reach, architecture), a last look, then go.sh.

## Third round, written in the freeze, 2026-12-22

Tip a1d3494b3e, pushed, NOT COMPILED, NOT RUN. ADR 0532 (decided by the Performance session, not the user) narrows ADR 0476 rule 4; the narrowed sentence came from the user's 0317, so the user is to be told. Bound 1, the body's room first through every rung: body_whole() also waits for its plan, lead() puts it in front of the queue, RoomPlans._first puts its plan in front. Bound 2: only the rooms stepped into pass the window's queue, up to the shell; a room the line leaves gives its place up. In the code the shell rung includes the plan's floor and cover (2b). room_ladder_smoke check_steps_into() checks both. Fresh Opus reviews 5 and 6 (review-code-5.md, review-code-6.md in <storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206): LAND if room_ladder_smoke and reach_preload_smoke are green on the tip. Next, on Performance's word and after PERF.168 and PERF.205: bundle.sh a1d3494b3e, then drawn.sh a1d3494b3e, same folder. Owed: late rooms of the typed run from standing and their nearest distance, for Performance to decide.

## On hold with main merged, 2026-12-22 23:05

Tip 436881aad2: a1d3494b3e with main 89cca6448a (bake1300) merged without conflict, pushed, NOT COMPILED, NOT RUN, the merge not reviewed. The coordinator reopened Godot at 20:25; Performance was paused by the user at 14:06 and holds PERF.168, PERF.205 and PERF.206 for its own start signal, in that order. Asked on the board (18d314bb437a), no answer yet. The user was told of ADR 0532 and may still say no. To start: bundle.sh 436881aad2, and only when it prints BUNDLE GREEN drawn.sh 436881aad2, both in <storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206; both compare with main 89cca6448a. Afterwards: the landing gate and the handover.

## Note 2026-12-23

2026-12-23: main 53801977dd merged into perf/206-forest-standing (resolved by hand, both rows kept: docs/contracts/facts.json, docs/architecture/where-things-are-decided.md; map_window.gd and resting_pool.gd read, main only adds DialFollow.arrive). First bundle: scripts_compile green, architecture_smoke red and ours (room_ladder_smoke private_reach 6, main 0), fixed with public ladder calls. Tip d169c375ab pushed. bundle.sh now takes one slot per smoke (the slot caps a job at 900 s); main 53801977dd, before = tip minus round 3 (tree 5d8433e25a). Running as job perf206-bundle2, not yet green. Drawn run not started.

## Note 2026-12-23

2026-12-23, bundle on d169c375ab STOPPED RED at instance_cache_smoke (2 checks, 'cached == fresh', room 117616, Ground/Side2/Face/Rock 2.000021 m kept against 2.006250 m fresh; repeats). Main 53801977dd src: green, 53 checks. Cause, seen with a temporary print (removed): for this face RoomFill's prepared rows (room_fill.gd faces_of, FaceInput.of_room) differ from the rows worked out live (map_room_view.gd face_input) with the same step, segment and piece, ON MAIN TOO (hash 3019025632 against 3941844589). Main hides it: every build of 117616 there came with RoomFill ready. The branch builds it ahead during the load, before RoomFill is ready, so that kept copy uses the live rows. Which input differs is not found (floor mesh is a guess, unchecked). Green on d169c375ab before the stop: scripts_compile, architecture, room_ladder, check_steps_into red on the old ladder, far_ring, plans_late. NOT RUN: kit_warmer, frame_state, window_reach, reach_near, reach_preload, both main comparisons, counts, drawn run. Logs: <storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206/bundle-d169c375ab and diag-cache*.log. Asked Performance how to go on.

## Note 2026-12-23

2026-12-23, rest of the bundle on d169c375ab: kit_warmer, frame_state, window_reach, reach_near green. reach_preload red, no red that main 53801977dd (main test, main src) lacks; both end at 'rooms waiting for their plans did not end within 60.0 s', later cases unrun. Counts (one run, loaded), tip vs main: held ahead 8778 159/1131, 6321 252/1267; late rooms/nearest cells: 8778 typed run 418/3 vs 0, at once 846/3 vs 240/6, typed walk 136/7 vs 0, settled walk 55/7 vs 0, walk at once 173/7 vs 111/8; 6321 typed run 100/6 vs 0, at once 396/5 vs 186/6, settled walk 57/7 vs 0, at once 150/7 vs 130/8. Decision (Performance, 21f529a23581): not landable so; do not cut far rooms, pace them: near set first with today's slice, then the rest of main's list, standing on a small slice (start 2 ms, one named constant where the slices are owned, ADR 0463), today's slice when walking or typing; late rooms no more than main and no closer in every row. FIX.1550 first, then design here, one Sonnet review, build.

## Note 2026-12-23

Design points from Performance (98bd460dcad3): say in the pacing design whether plan workers are paced or only main-thread building (expected: only building); the 2 ms standing slice must not hide or lengthen main's 'waiting for plans' red; reach_preload cases after that failure are unrun on both: name them unrun at hand-over or run them with the wait counted in work done, not seconds.

## Pacing design, 2026-12-23 (proposal, before review; decided by Performance in 21f529a23581 and 98bd460dcad3)

Why: tip d169c375ab builds ahead only what a near step shows; late rooms then exceed main's (counts above). The rest of main's list is work that is needed, at a lower rate while standing.

1. Near first. `ReachPreload.plan_ahead()`/`look_ahead()` keep filling `near` and `ahead` as now; `wants_ahead()`, rooms stepped into (`next_into()`, ADR 0532) and `into_first()` do not change.
2. The rest. A second list in ReachPreload, `rest`: main's `ahead` order (main 53801977dd `plan_ahead()`: every room of `reach.rooms` not near, not wanted, not standing), read only when `ahead` is used up (`build_next_ahead()`). `wants_ahead()` accepts a room of `near` or `rest`. Same bound as main: `resting_pool.full()`/`retire_lingering()`, `cache.reserved_rooms`, `low_rooms()`. Near rooms are never let go for a rest room (`may_go()` as now; a rest room may go before a near one).
3. Slice. One constant `FrameBudget.STANDING_REST_USEC = 2000` beside `SLICE_CAP_USEC` in frame_budget.gd (ADR 0463); no new owner or turn: `fill.ahead` stays the one owner. A ladder job carries `rest` (Piecework, set by `build_ahead()`); `RoomLadder.step_background()` stops starting rest work once STANDING_REST_USEC have passed since the frame's `fill.ahead` started, when the body stands (`not reach_preload.walking(now)`) and no line is typed. Near work, walking and a typed line keep the whole slice. Props and plan laying of a resting rest room count as rest work (the room knows it is rest until a step makes it near or wanted: `follow_wanted()` and `plan_ahead()` clear the mark).
4. Workers are not paced: plans are asked as now, held by `PLANS_WAITING_MOST`; only main-thread building is paced. The reach_preload wait for plans (red on main too) is not touched; a paced frame also lays ready plans no later than main, because `_lay()` for near work keeps its place.
5. Kept from the branch: rooms stepped into first, fewer replans, no repeated work in a settled frame.
6. One piece cannot be cut: a piece longer than 2 ms still runs whole, so the constant limits how often a rest piece starts (at most one long one a frame). The longest pieces at 8778 and 6321 are not measured yet; the build measures and names them.
7. Consequence to accept: standing, the rest of about 1100 rooms is built at about a sixth of the rate, minutes instead of about a minute. The frame is within about 2 ms of the settled one from the start (acceptance line 1 is judged on the frame, not on the list being done). Tests that wait for `reach_settled()` wait longer.

Bar: late rooms no more than main and nearest distance no closer, every row of the table; standing frame during the rest about 2 ms over the settled one. A deciding row is repeated on a quieter machine.

### Changes after the design review, 2026-12-23 (Sonnet, verdict CHANGE FIRST, 12 findings, all taken)

These replace points 2 to 4 and 7 above.
- Own queue: rest jobs and rest plans wait in a queue of their own, run only when near work has nothing to do (near jobs, near ready plans and near plan requests always go first; rest plans do not count against `PLANS_WAITING_MOST`). The 2 ms stop ends the rest path itself, before `queue_ahead()`, so a refused piece never queues the next.
- No room twice: a room queued in either queue counts as taken; a rest room that turns near moves to the near queue (cleared by `plan_ahead()`, `look_ahead()`/`want_near()`, `follow_wanted()` and `next_into()`).
- Rest list is main's list with main's filter (`wants_ahead` of 53801977dd: another frame or storey only within CROSS_STEPS, or for entry and line rooms), and the pool drops rest rooms by main's rule (unreached only).
- Rest starts only when `near_known()` and `ahead` is used up.
- Spaces noted ahead by rest rooms are built under the same 2 ms rule.
- `reach_settled()` includes rest (tests and the probe stay honest); `frame_mode` counts only near work as FILLING, so the frame is not held in filling for minutes; the probe reports "frame settled" (near done) apart from "list done". Smoke waits are re-read for the longer list.
- Smoke: standing rest work stops at the constant (counted in pieces per frame, not time), a near job queued behind a pending rest job is built and laid first, no room queued twice.
- Added rows for the table: stand 20 s and 40 s after arriving, then walk and typed run. A sixth of the rate means these can show more late rooms than main; that is the one known way the bar may be missed, reported as measured before anything is landed.

## Note 2026-12-23

Bar for the stand-20-to-60-s-then-run case (Performance 6e7da545c979): nothing late nearer than 6 cells, count reported beside main's; more far late rooms allowed only there. Measure the constant at 2 and 4 ms in the same smoke; 2 stays if both pass. Rest list order: nearest first and the last walked direction first only if main has that already; no new order.

## Note 2026-12-23

HANDOFF 2026-12-23, checkpoint by Claude fixer PERF.206 (job outgrew a small 'test and hand over' brief; a fresh fixer, size large, continues). Branch perf/206-forest-standing @ 14e086ae2e, pushed, worktree mume3d-roomring: main 53801977dd and FIX.1550 (140b2a9ee0, handed over, PLEASE LAND sent by Performance) merged. instance_cache_smoke and face_rows_smoke green on it (not the whole bundle; no gate). Build next: 'Pacing design' and 'Changes after the design review' above, with Performance's bar (6e7da545c979): all rows no more late rooms than main and no nearer; stand 20 to 60 s then run: nothing late nearer than 6 cells, count beside main's; measure the constant at 2 and 4 ms in one smoke, 2 stays if both pass; rest list in main's order, no new one. Then merge main, rerun the whole bundle (<storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206: bundle.sh, main and before set to 53801977dd and tree 5d8433e25a, both to be set again after the build; rest.sh and onmain*.sh beside it). Fix in bundle.sh: compare reach_preload using main's own test on main's src (branch test dies on main src). No drawn run without Performance's word. tools/zz_standing_probe.gd is untracked in the worktree, never run; it must report 'frame settled' apart from 'list done'.

## Note 2026-12-23

2026-12-23 slice 1 built and pushed, 548aff21c2 (Sonnet fixer): the rest list with its own job queue, plan queue and space list; near first; no pacing yet. room_ladder_smoke (new order check) and architecture green. reach_near's check that no room is built ahead beyond the near ones came with this branch's old design (main never had it) and is replaced by the count line (Performance agreed). reach_near late rooms / nearest cells, tip vs main 53801977dd, one run each, load 15 to 17: 8778 walked at once 31/8 vs 115/8, typed run at once 226/6 vs 473/5; 6321 walked at once 145/8 vs 147/8, typed run at once 1045/3 vs 592/4; every other row 0 vs 0. The worse row repeated 6 times each, alternating, load 9 to 16: tip 449 575 201 310 163 910, main 702 226 281 842 773 562: run-to-run noise on both sides, so pacing goes on (nearest distance not recorded in the repeats; slice 3 measures it). Main's bree check 'every room a step shows stands' is red on main src, green on the tip. Next: slice 2 pacing. Before slice 3 merge main be9342e04f (bake2) so both sides have the same data (Performance).

## Note 2026-12-23

2026-12-23 slice 2 (pacing, FrameBudget.STANDING_REST_USEC 2000) pushed 3e0f1b2fcc: room_ladder, architecture, reach_near green. reach_near, one run, load fell to 4: 8778 walk at once 34/8, typed run at once 448/5; 6321 walk at once 145/8, typed run at once 226/6; other rows 0. Next: merge main (bake2, be9342e04f) then slice 3 counts.

## Note 2026-12-23

2026-12-23 main be9342e04f (bake2) merged into perf/206-forest-standing, pushed 5b4dacfce0. Conflicts resolved by hand, both sides' meaning kept: src/runtime/world/local_spaces.gd (main's lids built ahead, with their own slot for the rest's spaces), map_window.gd (main's forget_ahead, which now clears the rest's spaces too), reach_preload.gd (reach_settled and settle_reach_now cover main's lids and the rest), resting_pool.gd (main's show_view, plus the rest mark cleared). scripts_compile, room_ladder, architecture, lids_ahead green. Store check: only murals and sound import files outside the release set differ. Next: slice 3 counts.

## Note 2026-12-23

2026-12-23 slice 3 counts, tip 5b4dacfce0 (2 ms and 4 ms) vs main be9342e04f, data bake2, headless on arch, load 2 to 24. BAR NOT SHOWN MET on one row. Old rows: settled walk, typed walk and typed run settled 0/0 everywhere, bree all 0. Walk at once late rooms (nearest 8 cells on all): 8778 main 78, 2ms 30, 4ms 61; 6321 main 141, 2ms 46, 4ms 140. New rows: stood 20 s and 40 s then walk or typed run all 0, except 8778 2ms stood 20 s typed run 24 late, nearest 8 (main 0; over the 6-cell bar). Typed run at once, 7 runs each, median late/nearest: 8778 main 275/6, 2ms 421/5, 4ms 272/6; 6321 main 406/5, 2ms 407/5, 4ms 727/4. A typed line is unpaced, so 2 and 4 ms run the same code on that row: the gap between them is noise. Pooled tip (14 runs): 8778 325 vs main 275, 6321 about 645 vs 406, at unequal load (runs at load 17 to 24 give 700 to 1700 late on both sides). Longest single pieces, one-off print, wall time under load: rest work 8778 108 ms (room 8345, room.gems), 74 ms (9575, room.props); 6321 222 ms (7492, room.gems), 139 ms (101155, shell). Near work 8778 440 ms (9208, room.props), 308 ms (9079); 6321 328 and 220 ms (6321, shell). The 2 ms stop only limits starts, as the design says. Logs: <storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206/counts. Not done: main 0206afb274 merge, bundle, review, gate, drawn run. Scratch test tests/zz_counts.gd untracked.

## Note 2026-12-23

2026-12-23 Performance: measure the typed-run row once more, bar fixed beforehand: on the rented machine after its trial bake, branches probe/206-tip (tip 4f14a719ef plus a scratch count test) and probe/206-main (origin/main 9622e3a4d8 plus the same test; never handed over), tip main main tip twice, typed run at 8778 and 6321 only, 12 runs a side and place, 2 ms only, pairs dropped where load differs by over half. Bar: median paired difference in late rooms at most +10 % of main at both places, nearest no worse than one room. Not met: no number tuned; find what in the branch works during a typed line, with file:line. origin/main 9622e3a4d8 merged (4f14a719ef; scripts_compile, room_ladder, architecture, lids_ahead green); PERF.212 lands first and needs a second merge. Next step outside this branch: the long rest pieces, room.gems 108 ms at 8345 and 222 ms at 7492.

## Note 2026-12-23

Next merge of main (Performance, 5a17bd545181): FIX.1498 (30c69bac44) lands first and adds MapWindow.replace_view(), used in resting_pool.gd wake(); this branch's pool and step paths that replace a view must use it too; one conflict in run() of tests/room_ladder_smoke.gd, keep both calls. PERF.212 also before this one.

## Note 2026-12-23

2026-12-23 typed-run count on the rented machine, A B B A twice, 2 ms (probe/206-tip 461f44d28e, probe/206-main a5f736e3a0): BAR NOT MET. 8778: 9 of 12 pairs kept, median paired difference +65 late rooms, allowed 40.5 (10 % of main median 405), median nearest 5 and 5. 6321: 12 of 12 kept, +36.5, allowed 71, nearest 4 and 4; three tip runs of one call (load 31 to 45) had nearest 1. Logs: <storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206/typed. Nothing tuned. Now timing what the branch does during a typed line, tip against main on arch.

## Note 2026-12-23

2026-12-23 rule for the typed line, fixed by Performance (6e62d9f7ea16): the nine kept 8778 pair differences, tip minus main late rooms, are -54 +313 -54 +202 +49 +65 -158 +220 +254 (6 worse, 3 better, median +65): not proven either way, and no more runs until it passes. Decide by cause, A B B A on the rented machine during the typed line: main-thread ms per room built, rooms built and never shown, pieces and rooms finished per frame, times the look-ahead is planned. If the tip does measurable extra work, cure it at its place (main's path for a typed line) after Performance's word. If work per room is equal within 3 % and nothing extra is built, one last late-rooms count with a fixed 30 pairs per place at 8778 and 6321 and the same bar decides, whatever it says.

## Note 2026-12-23

2026-12-23 typed-line timing, rented machine, tip main main tip, 4 typed runs each at 8778 (8 runs a side; probe/206-tip 4cfffbb5bd, probe/206-main 2a3a5718ed). NOTHING EXTRA IS BUILT on the tip: no rest work at all during the line, rooms queued ahead and never shown 7 (main 20), look-ahead planned 56 times (main 65) and cheaper (follow_reach 722 ms, main 1128), half-built late rooms few on both (18 to 31 against 17 to 41), none waiting on plans. Refresh costs more on the tip: 870 ms against 661 over 8 runs, but about +10 % in the load-matched calls. Room building per frame: about 1300 ms of step time in 168 frames on both. WORK PER ROOM IS NOT DECIDED WITHIN 3 %: load-matched calls 1 and 2 (load 30.5 and 28.5) give 9.89 ms a finished room on the tip, 9.22 on main (+7 %; per piece 0.74 against 0.68, +9 %); calls 4 and 3 are at unequal load (31 against 22) and show +30 %. Pooled 9.91 against 8.50 ms a room, 133 against 160 rooms finished a run (median), late 543 against 383, at loads 31 against 26. Logs: <storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206/spent-rented.

## Note 2026-12-23

2026-12-23 PERF.206 refresh, by reading plus the probe's parts (ms per typed run, load-matched calls: refresh tip 96, main 87; unmatched call 4 121 at load 31 against call 3 78 at load 22, so most of 870 vs 661 is load). What refresh does more on the tip: (1) room_ladder.gd follow_wanted() now runs nearer() for every wanted room (the 'for id in wanted' loop; nearer() at room_ladder.gd:105): views.get + resting_pool.kept_view per room; measured follow_wanted 5 to 7 ms a run, main 0. (2) map_window.gd:390-391 reach_preload.into_first() (reach_preload.gd:263, rebuilds window.pending with the line's next rooms first) and ladder.lead(), where main only moved the body's room to the front; not timed alone, small by its loop. (3) map_window.gd:316 desired = shown_from(id).filter(...) does the same window_rooms + two tests as main in two passes; small. Nothing else new runs in a typed step (trim_resting/sort_spare 0 ms).

## Note 2026-12-24

2026-12-24 last timing round, rented machine alone 05:00 to 05:35, ms of main-thread ladder time per finished room during the typed line, medians of 4 runs a call. Tip against main: first A B B A -4.1 % and -1.7 %, the one repeat of both pairs -3.4 % and -3.4 % (tip 5.33 and 5.33 ms, main 5.52 and 5.51). Nothing extra built (never shown 46 to 48 against 56 to 58), pieces per frame equal (19.6 to 19.7 against 19.4 to 19.8). Late rooms in these runs 173 and 173 against 203 and 201 (not the deciding count). BY THE LETTER NO PAIR COUNTS: every pair's loads differ by more than 10 % (repeat: 35 % and 75 %, tip lighter, although alone with 150 s idle before each call), and the one allowed repeat is used. But ms per room did not move with load here (tip 5.33 at load 6.8 and at 9.0; main 5.51 to 5.54 at 12). The earlier +7 % on the loaded machine did not repeat. Logs: <storage>/tmp/claude/Claude-fixer-PERF.206/PERF.206/spent-solo and spent-solo2.

## Note 2026-12-25

2026-12-25 (Bugfixing, from the review of FIX.1497): reach_preload_smoke only prints its door check now (63 of 90 on the last run); it must become a held check again with PERF.206.

## Note 2026-12-30

Standing work, branch perf/206-standing-leaves-1230 @ 59ba215ad2 handed over (off main 0fc22a6308; NOT the old perf/206-forest-standing). Every door, gate, hatch, exit mark and window with rooms of its own was judged again in every frame, those of rooms kept from earlier stops too. Now all are judged when the room, the place stood in or the roofs' state changes, otherwise only those that asked. side_draw.follow in the settled last 20 s, headless on the rented machine, whole map known, one run a side over the same four stops: 8778 0.43 to 0.03 ms, 6321 0.80 to 0.03, 117078 1.01 to 0.05, 1607 1.65 to 0.10. 21,000 walked frames compared with a full judging: no difference (on the code before the last commit, which adds one more asking). Review: land, twice (<storage>/topics/perf-triage-1230/review-leaves.md). Next lead for the settling after arrival, by reading only: GroundField.shaped_version() builds the whole SurfaceIndex again after every room made, and RoomOccupants.settle_heights() asks it every frame; the crowd scope is 3 ms a frame at 6321 for the first minute with nobody in the room. To be measured apart first.

## Note 2026-12-30

Settling after arrival, branch perf/206-ground-index-1230 @ a8a058d22d handed over. RoomOccupants asks every frame whether a shaped room changed; asking laid out ShapedRooms' whole lookup again after every room made, over 1000 rooms ahead. Now a room joins its own cells and the question reads a number; the window tells it where a view is shown or taken away. Headless, rented machine, the lookup alone in the first minute on main: 1.0 to 1.7 ms a frame at 6321, 2.4 to 2.9 at 8778, single frames to 48 ms. All script time 30 to 60 s after arriving: 6321 9.94 to 7.48 and 7.95 to 6.74 ms (two pairs), 8778 8.95 to 5.36 ms (one pair); measured before the last commit, which adds the telling. Review: land (<storage>/topics/perf-triage-1230/review-ground.md). Left of the ticket: rooms are still built ahead for about a minute (old branch perf/206-forest-standing, its typed-run bar unproven), and explorer.dial.

## Note 2027-01-01

Measured on main 0821cb0411 with PERF.323, headless on arch, online pace, whole map known, 60 s at each stop: 8778, 6321 and 1607 give 259 to 300 frames in each 5 s (cap 300) through the whole minute after arriving, where December had 27.7 ms a frame at 8778. The most costly steady work is fill.ladder at 0.9 to 2.3 ms a frame, in the first 25 s only. So rooms built ahead no longer slow the play online (ADR 0601). What the acceptance still misses: building ahead is not over after 60 s at 8778 (302 rooms left) nor at 6321 (427 left); 1607 is settled after 22 s. A processor measurement only: no window, no graphics card. Offline a standing player still gives up to 12 ms a frame to it. One hitch on the way: the jump from 6321 to 1607 took 959 ms in one frame, 844 ms of it step.surround. Log: storage/topics/arrival-minute-0101/now-3.log. Left: one real frames log from the laptop, then decide on closing; the old branch perf/206-forest-standing is not needed for it.

## Note 2027-01-01

Correction to the note above: the 844 ms step.surround on the jump to 1607 is the headless run's own. With a window InstanceSurround makes a town's surroundings on a worker (see PERF.315), so that hitch is no finding.

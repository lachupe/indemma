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
implementers: ["58288bfa-2776-45f4-940f-1e243f4ae67f", "Claude fixer PERF.206", "worker-fixer-PERF.206-3ec33f88"]
stage: "in-progress"
branch: "perf/206-forest-standing"
worktree: "mume3d-roomring"
assignment: {"session": "worker-fixer-PERF.206-3ec33f88", "name": "Claude fixer PERF.206", "machine": "archalpha", "worktree": "mume3d-roomring", "branch": "perf/206-forest-standing", "started": "2026-12-22T08:07:49Z"}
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

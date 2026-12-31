---
id: "PERF.307"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"live": "Recorded online walk: arrival to drawn text median under 33 ms, 95th under 66 ms"}
topic_plan: "self"
fast_check: "input_output_delay_smoke, heartbeat_smoke, link_transports_smoke"
deep_check: "one live walk with all-log and frame recorder, read with the kept scripts"
landed: "a668eabe4544 2026-12-31"
implementers: ["8378c501-9248-5fc2-ba5e-bacd848d9b91", "8806b3b9-8c9b-5e86-9527-f2e0cc4c6d2b", "Fast link", "Optimize"]
review: {"reviewer": "indemma-reviewer (fresh agent, three looks)", "model": "opus", "day": "2026-12-31", "sha": "d38341e38d", "verdict": "land", "check": ["frame_budget_smoke", "kit_warmer_smoke", "lighting_smoke", "test_frame_scopes.py"], "measured": "main-thread instructions a frame: standing 34.0 -> 32.0 M, walking 55.3 -> 47.2 M", "remaining": "the laptop walk after landing: median under 33 ms, 95 % under 66 ms", "source": "storage/perf/hud-first-1230/review-idle.md", "landed": "a668eabe4544 2026-12-31", "topic": {}, "recorded_by": "8378c501-9248-5fc2-ba5e-bacd848d9b91"}
stage: "live"
stage_note: "Missing to close: the rest of the work: the laptop walk after landing: median under 33 ms, 95 % under 66 ms; a review of what landed (it judged d38341e38d, the work is a668eabe4544) \u00b7 planned: live \u00b7 Recorded online walk: arrival to drawn text median under 33 ms, 95th under 66 ms"
---

# PERF.307 — Text, room and avatar first: a key leaves at once and MUME's answer is drawn before the world reacts
## Goal and scope

Request: the user, 2026-12-29: "Playing online is still perceived as very slow. Can we check the whole chain of receiving the
data, showing the data and commands going in the opposite direction." "The goal would be to ensure outgoing commands are sent
instantly. Incoming data is NOT slowed down by anything and if possible is rendered in at least 2 things ASAP: Log / Transcript
and Room Info. This two must be almost detached from the rest. The rest may be rendering lazily (almost, not realy, just lower
prio)". "(actually avatar would be great second candidate)".
The user, 2026-12-29, on the measures: "We should care about metrics: signal arrived, how fast is it on the screen; button
pressed, how fast does it leave the application (users machine)". These two, end to end, are what this ticket is judged by; the
stages in between only explain them.
Outcome: a key's command is on the wire at once, and MUME's answer shows in the Log, the Transcript, Room Info and the avatar's
step before the rest of the world reacts to it. The rest follows within a few frames.
Not here: the cost of single world pieces (PERF.205, PERF.206, PERF.50), which stays with their owners.
Depends on: none.
Constraints: ADR 0463 (commands and text first in every frame), ADR 0223 (the link's limits). MUME's packages keep their order
for the session's state: triggers, `#action` and the readers see exactly what they see today. Only drawing is put off.

Fact and owner: `input.send_delay`, `output.show_delay` (`DelayMeter`), `link.heartbeat` (`LinkThread`); new: the owner of the
late reactions.

## Acceptance

- In a recorded online walk, from MUME's bytes arriving to the drawn frame with their Log line and Room Info: median under 33 ms
  and 95th under 66 ms on the laptop (before: 88 and 249).
- A key's wait before the game looks at it is measured too, and its 95th is under 16 ms in the same walk.
- With every frame made 200 ms long by a test, a typed line is on the wire before that frame ends, and a line from MUME is in the
  next picture drawn.
- Order kept: the same recorded session gives the same lines in every tab, the same triggers fired and the same room state.
- Nothing put off is lost or left stale: people, doors, minimap and the room's things are right within 100 ms of the last package.

## Validation

`input_output_delay_smoke`, `heartbeat_smoke` and `link_transports_smoke`, extended with the long-frame case and the order case.
Then one live walk with the all-log and the frame recorder on, read with `<storage>/perf/fast-link-1229/live.py` and `cmd.py`.

## Decisions and evidence

Laptop, real MUME, 2026-12-27, code `049c22b380` (`<storage>/perf/live-1227-position/`, online part from 12:52). The all-log and
the inspector were recording, which adds a few ms a frame. Hidden-window stretches (FIX.2085, fixed since) are left out.

| What | median | 95th |
|---|---:|---:|
| Frame time | 35.6 ms | 60 ms |
| Key pressed to the game looking at it (worked out from the frame times; the meter does not see it) | 20.5 ms | 152 ms |
| Key looked at to the command sent (108 samples) | 9.2 ms | 36 ms |
| MUME's bytes arrived to the frame drawn (461) | 88 ms | 249 ms |
| of that, the text handed to the Log to the frame drawn (385) | 58 ms | 154 ms |
| One move's packages dispatched on the main thread (150 moves) | 72 ms | 190 ms |
| of that, before the first text line | 36 ms | 100 ms |
| of that, before the position | 47 ms | 121 ms |

- The socket, TLS and MMapper's core are not the cause: they run on `LinkThread`, which looks every millisecond.
- The Log's own drawing is not the cause: `hud.console` 1.6 ms and `session.terminal` 4.9 ms in the heavy frames.
- Cause 1: readers do their drawing work inside the package's call, in order, so the text waits behind it. Mean time following a
  package in a move, by the all-log's stamps: Map.Position 22.5 ms, Room.Chars.Add 13.5, Room.Info 10.0, Room.Chars.Remove 7.8.
- Cause 2: a frame that holds new text still does all its other work before it is drawn (heavy frames: 91 ms median, 349 95th).
- Cause 3: keys and packages are looked at once a frame (Godot pumps the window's events before each iteration only).

Proposed order (Claude, 2026-12-29; each step measured before the next):
1. Measure the missing waits: key to the wire stamped on the link's thread, arrival to the Log, Room Info and avatar drawn apart.
2. Readers only record state in the package's call. Drawing reactions (people, doors, things, minimap, target bar) go to one late
   queue, merged by kind, worked off in slices after the frame with the text is drawn, never older than 100 ms.
   That frame also skips streaming and other world work.
3. Split the step (`Navigator.take_room`): the avatar starts walking and Room Info changes at once, the room's people, light,
   horizon and minimap go through the late queue.
4. Look for keys several times a frame at fixed safe points (`DisplayServer.process_events`), and drain the link's text once more
   just before drawing.
5. Only if 1-4 miss the target: a trial of drawing the interface without redrawing the 3D world (the world in its own viewport).
   Godot's separate render thread is not proposed: the engine itself advises against it.

Step 1, 2026-12-29: `DelayMeter` now times both ends inside the machine. Button to wire starts at the last time the game looked for
input before the press (Godot gives a press no time stamp, so it is the most it can have been) and ends when the link's thread has
written the bytes. MUME's bytes to screen starts at the socket read and ends at the drawn frame, for anything, the text and the
room apart. In `heartbeat_smoke` with a frame held for 500 ms: from the key being seen to the bytes written 0.45 ms; the text waits
for the whole held frame.

Arch, no picture, stand-in MUME, 20 steps on 94211f3094 (`<storage>/play-server/20261229-185421-fastlink2`, read with
`<storage>/perf/fast-link-1229/wire.py`): core's package to the position handled 24 ms median, 44 at the 90th; to the last package 29
and 49, worst 398. One recorded step frame took 113 ms, 92 of it `session`. The stamps are too coarse to share this out by package.
Not measured: anything drawn. The off-screen run grew to 12.8 GB with swap nearly full and earlyoom ended it: do not repeat it while memory is tight.
The stand-in MUME crashes on an exit whose target is no room number (tools/play_server/stand_in.py:205), which ended the walk.

## Handoff / resume

Handed over by the user's word, 2026-12-30, to the session "Optimize" (mume-9d, 8378c501, the other Claude account on arch).
The user, 2026-12-30: "Handover to Optimiza session on the other claude agent".

Updated: 2026-12-30 CET
Commit: perf/307-fast-link-1229 @ 94211f3094, pushed; worktree `mume3d-fast-link`, clean, set up, goes with the ticket
Implemented: step 1, the two measures
Validation: quick gate passed on 94211f3094 (4 smokes, 6 Python modules). No independent review, no landing gate, not landed
Next action: step 2 of "Proposed order"
Blockers / unverified:
- The user was asked twice whether to build steps 2 to 4 and answered with the two measures, then with this handover; no plain yes is
  on record. His first message does ask for it: "The rest may be rendering lazily (almost, not realy, just lower prio)".
- The targets (button to wire 8 ms median, 16 ms 95th; bytes to screen 33 and 66) are Claude's proposal, not confirmed by the user.
- The baseline walk is queued with the session Live testing on 94211f3094; it needs the user and has no date. Take it before step 2 lands.
- No drawn figure exists for today's main; the table above is from 2026-12-27 code.
- Not looked at: the all-log's own cost in play, and Windows and macOS.

## Progress 2026-12-30

State: branch perf/307-fast-link-1229 @ da80f3dcfd (main merged at a4ff71d72f), WIP, pushed. Benchmark and two smokes queued on arch. Found, from the player's own live session of 2026-12-27 and a headless walk of 23 steps: - In 282 heavy frames of the live session `session` held 22.6 ms median, 73 ms at the 90th, with no named owner. The developer options were on there, so the Inspector's record ran: it compared the whole state twice a package. It is a suspect, not proven; `<storage>/perf/late-1230/inspector_bench.gd` measures off, old and new in one process. - MUME's order in a step: Vitals, Event.Moved, Room.Info, Room.Chars.Set, then the text, then Map.Position. The crowd and the doors are drawn before the text is looked at, and the crowd is laid out twice (at the Set and at the position). - The headless walk's times are not usable: arch was swapping and the link dropped. Next: read the benchmark. Then step 2: the crowd's drawing, light, land, horizon and minimap leave the package's call and run after the frame with the text and Room Info; packages keep their order. Limit: the live session's frames took 35.6 ms median, so 33 ms from bytes to screen cannot be the median without shorter frames.

## Benchmark 2026-12-30

One move's 22 packages, no map, headless, 60 rounds interleaved (`<storage>/perf/late-1230/bench-ab-result.log`), on 642ba49435: no record 43.5 ms median, the old record 49.9, the new record 47.5. The developer options' record costs about 6 ms a move and the change wins about 2.4 of it: it is not the main cause, as the note above suspected. 43.5 ms go to the readers with no map loaded. Next: the same benchmark by reader, then choose what leaves the package's call.

## Progress 2026-12-30, by reader

Benchmark by reader, 2026-12-30 (no map, headless, quieter machine): one move 25.9 ms median, 14.8 of it Room.Chars.Set, chiefly the crowd's rebuild, which stands before the text; the text itself about 2.5 ms. The live session of 2026-12-27, frames with a step (111): `session` with no named owner 54 ms median, crowd 14 ms and step.people about 8 ms average; light, land and horizon together under 2 ms, so they stay where they are. CORRECTION to "Benchmark 2026-12-30": the developer options' record was on in that session (about.json: recording true) and one comparison of the whole state took 1.35 ms there against about 0.1 in the benchmark, whose session is nearly empty and has no bytes from MUME. Two comparisons a package and one per read make 50-60 ms a step, which fits the unnamed 54. Not yet measured directly; perf307-parts measures the record's parts with a full session. Step 2 as built (not yet tested): LateWork, one queue on the link. Room.Chars' drawing listeners, the people's places and the things on the floor run in the next frame in MUME's order; whoever reads a figure earlier brings the queue up to date first; offline and direct feeds stay immediate.

## Correction 2026-12-30, the record is not the 54 ms

Measured with a full bag, wire bytes and secrets to mask (perf307-parts, 60 moves): state() 0.02 ms, catch_up 0.06, masked 0.07, the wire's bytes 3.6 ms a move; about 9 ms a move for the whole record. The 50-60 ms estimated in the note above is wrong. The unnamed 54 ms of the live session's step frames is still unexplained. Next: a headless walk with the map (late-walk3), every reader, the decoder (session.decode) and the queue's read (session.take) named.

## Progress 2026-12-30, who asked too early

Walk late-walk4 (17 steps): the queue was forced in every step by one caller, SessionController.on_group_changed -> RoomOccupantsParty.party_changed, because MUME's group update comes with each step. It now runs late, and so does the settle in CombatDirector.pick_opponent. tests/late_step_smoke.gd holds it in the whole client. Limit from ADR 0601: while the player stands still and visible scenery is missing a frame may last 33 ms by the user's decision, so 33 ms from bytes to screen cannot be the median then; the before/after must split steps from standing still, and filling from filled. step.surround took 407 and 453 ms in two steps of a headless walk (a new indoor level), 0.1 ms median live: a finding for its own ticket. The stand-in dropped the client twice at the same step of walk.txt (the second 'send east' after the farmer): not looked into.

## Results pulled 2026-12-30

Measured again from what there is, 2026-12-30 (the user: "RTT from the key press to mume and back, show on the screen. Right now I can feel there is quite some lag"; "Pull the results, review and analyse the code again"). Nobody has played with this branch's two measures: they are not on main, and the laptop was offline. Real sessions: laptop 2026-12-27 (every frame recorded) and 2026-12-28/29 (rows every 10 s, minute warnings). - Network: ping to mume.org from the test machine 28.5 ms average (25 to 31). - Sessions of 12-29: MUME's output to the drawn frame, 95th in each session's last warning 730, 1863, 211 and 119 ms (one session has none). The first two may hold stretches with the window unfocused or unseen. The 211 is the best sample (512 answers); there key to send had a 95th of 39 ms and 20 sends left a frame late. - Ordinary frames 12-28/29, window focused (588 rows): 25.5 ms median, 36 at the 90th; the GPU 13.4. - Step frames 12-27: 183 ms median, 374 at the 90th; the main thread itself runs 176 of it, so it is our own work, not waiting. Session readers 53 ms median, HUD 13, step 12, crowd 8.5, after the nodes 19, drawing 13. - Frames over 250 ms in play, 12-29: 32 in five sessions. side_draw.under_body (wall tiles under the body uploaded at once, PERF.205) up to 2.9 s, discovery up to 2.6 s, step.surround up to 0.3 s. - Not seen by any measure: what comes after frame_post_draw. The GPU, the wait for the display (VSync on) and the compositor. Conclusion: text is drawn only at the end of the frame that also carries the whole step. The late queue takes the people out of it; the rest of the step still stands before the picture. Proposed next: draw the picture with the text before the world's nodes run (drain in SceneTree.process_frame, whose deferred calls are flushed before the nodes, then RenderingServer.force_draw), then keys looked at more often, then the display's queue.

## Note 2026-12-30

2026-12-30: ADR 0611. The step's world work now waits behind the first picture. Headless walk of 22 steps on arch, same walk before and after the split: MUME's text drawn 24.5 -> 14.1 ms into the frame at the median, 72 -> 20.5 at the 90th percentile, 1189 -> 191 worst (its whole frame 1557). Keys looked for three times a frame: noticed after 66 ms instead of 143 on average in made-slow frames (12 presses each, virtual screen). Not measured: a real screen, the laptop, the cost of the second drawn picture on its graphics chip. Branch @ 0f8bcb8cae, review running.

## Note 2026-12-30

2026-12-30, review of 0f8bcb8cae: HOLD. Answered on the branch: a left room's waiting people are dropped instead of drawn before the new room's text; client pictures wait for the whole drawing; facts row corrected; tests for two steps read together, the room card in the early picture, the second key look. The second picture under VSync, measured on a virtual 60 Hz screen (arch, Forward+, VSync on, an empty scene): it does not wait for the display, 2.4 ms a draw, a 100 ms frame 103.2 -> 105.7 ms. map_smoke fails on Space stack:119840, which is FIX.2393. Open: the walk on the laptop, before and after, and what the second drawing of a full scene costs its graphics chip.

## Independent review 2026-12-30 · 2afd43b64b56 · indemma-reviewer (fresh agent, third look)

- reviewer: indemma-reviewer (fresh agent, third look)
- model: opus
- day: 2026-12-30
- sha: 2afd43b64b56
- verdict: land
- check: late_step_smoke, late_people_smoke, heartbeat_smoke
- measured: MUME's bytes to the drawn picture: median 38.2 ms, p95 57.6 ms (arch, full map drawn, VSync, 20 steps); the early picture costs 9.8 ms
- remaining: the laptop: online walk before and after (acceptance 1, 2) and a look at the picture; a replay comparison (4); 100 ms for doors and things (5)
- source: <storage>/perf/late-1230/review-307.md, Third look
- recorded_by: 8378c501-9248-5fc2-ba5e-bacd848d9b91

## Note 2026-12-30

2026-12-30, the same walk of 22 steps with the full map drawn (arch, RTX 3060 Ti, VSync on a hidden 60 Hz screen, stand-in MUME), one run each, MUME's bytes to the drawn picture, every package: main 9bd4964454 median 39.3 ms, 95th 150.0, worst 176.6 (n 33); this branch 38.2, 57.6, 58.9 (n 28; frames with a position 38.0, 55.6, 57.6, n 21). The median holds many packages without a step, which were quick before too. The early picture costs 9.8 ms a step. Reviewer's third look at 2afd43b64b: LAND, ticket OPEN for the laptop. Logs <storage>/jobs/perf307-drawn0b.log and perf307-drawn1.log; reader <storage>/perf/late-1230/drawn.py.

## What the early picture costs a step (2026-12-30)

One client, full map, hidden 60 Hz output on the test machine under heavy load, the early picture switched on and off in turn, 13 recorded steps each way. With it: text drawn 64 ms into the frame (p90 77), whole frame 160 ms (p90 191). Without it: whole frame 136 ms (p90 153), the text only with that picture. Own CPU work 55 against 53 ms. The cost is the one extra picture (31 ms avg here, about 10 ms on a quieter machine) and its wait; no other hidden work was found. This is the trade ADR 0611 chose, so nothing was changed. Small sample, loaded machine: the laptop walk after landing decides.

## The two delays beside the FPS (the user, 2026-12-30)

The user: "Is it possible to add both numbers as metrics, next to FPS, on the dropdown?" and "And add the whole section, with rolling window, mean, and P50, P95 and P99 values. Add the rolling window value next to FPS on the panel". Built on perf/307-delay-card-1230 (on top of the branch handed over): DelayField beside the FPS shows key press to sent over MUME's text to drawn, the mean of the last 60 s; the FPS card and the field's own card give mean, P50, P95 and P99 of the last 60 s and of the last 512. Claude's choices: a window of 60 s (keys are few), the mean on the panel, shown and hidden with the FPS.

## Review of the delays beside the FPS (2026-12-30)

indemma-reviewer, a fresh agent, read 2277739c22..HEAD of perf/307-delay-card-1230: HOLD at 67a2a96a87 (a full ring's sample times had no guard; no green strip test yet), then LAND at e889d5d720 on the condition that the landing gate passes there with top_strip_smoke and input_output_delay_smoke. It did: 23 of 23, both among them. Left for the next docs edit: docs/current/hud-and-input.md still says 'Both fields are a StatField'; there are three.

## Next: text ready a few ms after its packet (the user, 2026-12-30)

The user: "I guess I talk about the number from received net packet to handed it over to 'draw it in the next vsync' moment. I guess for graphics this is more complicated. How can we improve exactly the text rendering part?" and, on the plan: "Ow, will that really work? First, please get a review from fable and codex, including details graphical and threading parts". The plan is <storage>/perf/hud-first-1230/plan.md; both reviews go beside it. Nothing is built before they are read.

## Two reviews of the text-first plan, and a Wayland fault (2026-12-30)

Fable and Codex, independent, read-only (<storage>/perf/hud-first-1230/fable.md, codex.md): both say the plan does not deliver 3-8 ms as proposed. Agreed: the cost of the second present and its wait for the screen was never measured apart from the drawing; 13 ms pickup and 1-2 ms drawing are unsupported; a draw in the middle of the world's work shows the old text, because deferred calls and canvas redraws are flushed only at fixed points; copying the finished picture, an own window and the separate render thread are no way; the world in its own viewport is possible but touches camera, picking and scaling. Both: measure first, with the 3D of the root switched off around the early draw. Codex also found a real fault in the branch handed over: on native Wayland, where Godot imitates VSync, the extra key look can wait up to 1 s in every frame (checked in the 4.7.2 source: DisplayServerWayland::process_events, try_suspend). The landing was put on hold; KeyLook no longer looks again on Wayland. The user's laptop played on X11 on 2026-12-27 and was not concerned.

## What counts: our part only (the user, 2026-12-30)

The user: "We dont care about this vsync cost. User may have 600Hz monitor and vsync off. There we have no control and no authority, we hope for the best. We need to get OUR part perfect". So the number to bring down runs from the packet read to our picture handed over, without the wait for the screen; measured with VSync off.

## Handed over again after the hold (2026-12-30)

perf/307-delay-card-1230 @ f4f16b02ae, gate 23 of 23. The reviewer's third look (HOLD) found that on Windows and macOS a look for keys inside the frame can hold the game while the window is dragged; KeyLook now looks again on X11 only. Fourth look: the game code is right, the new smoke check did not run; moved, gate green, which was the reviewer's condition.

## A full log no longer holds up new text (2026-12-31)

Handed over: perf/307-full-log-1230 @ e136affdcc, gate 26 of 26. Replaces perf/307-steady-cost-1230 (do not land that one). It contains perf/307-delay-card-1230. Measured on the rented machine, 4 new lines into a full log, median: 1000 lines 4.5 ms before, 0.10 after; 10000 lines 60.8 before, 0.11 after. Before = f4f16b02ae, after = fda57b1caa, whose src/ is the same as the tip's. The old lines now leave one by one in quiet frames: 0.65 ms median, 2.4 p90 at 1000 lines (the shipped size); 19.4 median, 23.4 p90 at 10000, a weak spot left open. The branch also cuts constant costs: the recorder's state is compared at most every 250 ms, and the corners read no whole log to see if it holds text. It steadies late_step_smoke too. Independent review: HOLD at decbb6ebba (a drag selection was lost, a smoke expected the old order, no figure), all answered; second look LAND at e136affdcc on a green gate, which it has. Checks that prove it: time_gutter_smoke, session_smoke, inspector_smoke, hud_corners_smoke, tests/test_written_label_contract.py. The ticket stays open: the live walk on the laptop is not measured, and the frame's own script time and the drawing of new text without the world are still to do.

## Trial: new text drawn over the last picture of the world (2026-12-31)

Trial only, not built. The world is drawn into a hidden picture of its own, and the early picture draws only the panels over the last one. Arch, 87 pictures, median / p90: early picture today 9.0 / 11.4 ms, panels only 1.8 / 2.3; ordinary pictures cost no more through the hidden picture (9.2 / 10.5). At two moments the result was the same as a normal redraw pixel for pixel (Forward+ only). Still to do for a real version: window resize, transcript view, render scale, GPU time (read from the main window in frame_budget.gd and shader_warmup.gd), the shader warm-up, Mobile and Compatibility. The trial's code is in <storage>/perf/hud-first-1230/.

## Less repeated work in every frame

Branch perf/307-idle-frame-1231 @ d38341e38d, contains perf/307-full-log-1230. No bake, nothing changes on screen. Measured on the test machine with the stand-in MUME, main thread, this branch's own changes against the code before it (main's rule for the wall faces, PERF.206, is in neither side). Processor instructions per frame, two rounds each: standing 34.0 M -> 32.0 M (-6 %), walking 55.3 M -> 47.2 M (-15 %). Repeats agree within 3 %; milliseconds on that machine swing by a third with what else runs, so instructions are the number to compare. What went: walls out of reach are passed over before their rooms are read; only holders with a piece that fades over the figure are searched; lamps that are out and out of reach are left alone; special houses that are whole are not asked again; the costliest owners of a long frame are picked without sorting all; the early picture and the second key look name their time. How it was found: Godot's own script profiler over --remote-debug (function table and queue limits raised in project settings) for calls and time per function; perf with a Godot built with function names for the engine's share. Of the main thread's processor work while standing, 65 % is our scripts and 16 % drawing. Still open: the laptop walk (median under 33 ms, 95 % under 66 ms) after both branches land.

## Independent review 2026-12-31 · d38341e38d · indemma-reviewer (fresh agent, three looks)

- reviewer: indemma-reviewer (fresh agent, three looks)
- model: opus
- day: 2026-12-31
- sha: d38341e38d
- verdict: land
- check: frame_budget_smoke, kit_warmer_smoke, lighting_smoke, test_frame_scopes.py
- measured: main-thread instructions a frame: standing 34.0 -> 32.0 M, walking 55.3 -> 47.2 M
- remaining: the laptop walk after landing: median under 33 ms, 95 % under 66 ms
- source: storage/perf/hud-first-1230/review-idle.md
- recorded_by: 8378c501-9248-5fc2-ba5e-bacd848d9b91

## The laptop's extra 3 ms after the main step: where it starts and stops, and what it is not

Read from the laptop recording of 2026-12-27 (build of that day), then tried on the test machine with the user's window layout and graphics settings. - It is not constant. The time between the last node and the drawing was 0.8-2.1 ms until 12:54:23 local time, then 4-5 ms for minutes, about 3-4 ms later, and mostly 1.1-1.7 ms from 13:27:24 to the end. The rise came in one frame with eight packages, one second after the player typed 'news'; the fall began at 13:27:11 with a rewrite of the text log, two seconds after a group tell about a dialog. - It is processor work, not waiting: the main thread ran 34 of the 35 ms. Fast and slow cores give the same times (nodes 20.5 and 21.5 ms), but the core is read once a second only. The processor's clock is not in the recording. - It is not the pointer or the hover card: in the 27 frames where the card's work switches on or off, the time stays the same. - With today's code (idle-frame branch) it does not appear: 0.04-0.07 ms at rest, with a group, tells in the log, look, exits, news with its window, inventory, equipment and three creatures in the room. A count of every redraw shows only the two counters in the top strip, about once a second each. Layout passes and size changes: none. - Suspected and not confirmed: the Communications window laying itself out again each frame before f2a9287e42 (2026-12-29). With that fix taken out, 0.06-0.1 ms with the window open and 40 tells. Not tried: the window scrolled up to older messages, and the build of 27 December itself. - Part of the recording is older than later fixes: the event recorder's 2 ms a frame (session.inspector) was measured before 48a95a5de (PERF.268, 2026-12-27) and da80f3dcfd (2026-12-30). Next: a new recording on the laptop after the landing. If the time after the main step is still above 1 ms there, count redraws and layouts on the laptop itself; otherwise this part is closed.

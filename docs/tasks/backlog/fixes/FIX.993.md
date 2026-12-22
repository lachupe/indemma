---
id: "FIX.993"
kind: "fix"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "b2e86f0c7a16 2026-12-10"
closed: "2026-12-10"
---

# FIX.993 — The HUD's action buttons and target bar rebuild on the main thread: 15.1 s and 8.3 s of one tour
## Goal and scope

Under PERF.50 (blocked frame time under 15 ms). The arch laptop-preset tour on perf/14b-dressing (RAN line: cumulative usec per
FrameBudget owner) put two HUD owners at the top, above room building:
hud.action_buttons 15.1 s, room.build 12.5 s, hud.target_bar 8.3 s, dress.lay.settle 5.6 s, cover_clutter 5.5 s.
The HUD should cost next to nothing while the player walks: find what these two redo per frame (layout, texture or text rebuilds on
unchanged state) and make them work only when their input changes.

Owned paths: src/runtime/hud/ (action buttons, target bar).

## Acceptance

- In the same tour both owners fall below 1 s each; nothing else on the HUD changes in look or behavior.

## Validation

perf_tour.sh --mode=gpu --preset=laptop, RAN line before and after; the HUD smokes in quick_gate.

## Decisions and evidence

Laptop asked for its own ticket on 2026-12-07 20:42 so it is not lost behind FIX.991 (foliage bounds readback).
Tour runs: storage/perf/tour/runs/ (arch, labels standins-*/perf3-14a-*).

## Accepted

The user, 2026-12-10, after a laptop play test of main 8b9d7b63ce (verbatim): "one thing we managed for sure - the fps and snappiness feeling is way, way better." and "Well, i guess you can mark quite some tickets as finishjed". Closed on that word; the slow arrival detail at start is PERF.95, walking outrunning the building is PERF.36.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: branch fix/993-hud-on-change
Implemented: HudInputs (one dirty-flag mechanism); the action rows, the fight line and the Log's scroll-bar mirror on it;
InputBindings indexes its chords by command once per lay (the repaint's real cost); facts row hud.repaint with its forbid
Validation: quick_gate passed (4 of 4 + 162 Python modules); six HUD, bindings and log smokes green; laptop tours and a fake-feed probe before/after (below)
Next action: land; PERF.92 moves the other pieces (known list of hud.repaint)
Blockers / unverified: one fight-line repaint still costs ~1.1-1.4 ms (its seen key and six model answers), on change only

### 2026-12-08: handed back (arch worker winds down)

Filed only, nothing worked on. Unowned; next action as its Goal says, measured on a tour's RAN line.

### 2026-12-10: new figures (room-ladder design, ADR 0313)

The PERF.43-after tour (gpu, laptop preset, 2026-12-10) still puts them first on its RAN line: hud.action_buttons 13.0 s and
hud.target_bar 7.5 s over the whole tour, ahead of room.build 7.2 s. In the long-frame log they average 3.3 and 2.0 ms in every
long frame (about 5 ms of HUD per frame, more than room.props' 4.5). From the code: `ActionButtons.process_frame_work` checks
`character()` and recomputes its visibility every frame; `TargetBar.process_frame_work` runs `refresh()` and `fold_to_fit()`
every frame (a deliberate poll: MUME renumbers targets). Fix direction: work only on change (signals from RoomChars, the
action model and the character), with fold_to_fit only when the text or size changed. Not filed again: this ticket stays
the one for it. It is independent of PERF.88/89/90.

### 2026-12-10: the user's words and the rule (worker, branch fix/993-hud-on-change)

The user, 2026-12-10: "The action buttons and target bag got to be fixed! Are room info, stat panel, minimap etc better?"
and, on the HUD cost: "Shall we build sort of dirty flags?"

Cause: ActionButtons and TargetBar recomputed everything every frame (per-button hints and ActionFacts, the fight line's
whole key with its key lookups, labels, assist, rescue and the model's answers) and only then compared with what they
showed. Rule: one mechanism, HudInputs (src/runtime/hud/hud_inputs.gd, facts row `hud.repaint`): the inputs' signals and
a few O(1) facts mark a piece dirty, and it repaints at most once a frame, only when dirty; time-driven parts (the ring,
a lit press, a wait, the fold) run only while they last. The other HUD pieces' own `_process` are the row's `known`
list, removed by PERF.92. Guard: tests/hud_on_change_smoke.gd. Notes: <storage>/perf/hud-1210/NOTES.md.

### 2026-12-10: scope widened by the user (relayed by the coordinator)

The user, 2026-12-10: "1 logs, transcript? quick action?" and "I mean, likely any UI we have depends on mume input".
So the rule covers the whole UI: every HUD/UI piece recomputes only when its inputs change (the MUME packages it reads:
prompt and vitals, room, chars, combat, text; and local input: keys, settings, window size, target), through the one
mechanism (HudInputs); only an animation in progress ticks, and only while it runs. The contract forbids unconditional
`_process` work in src/runtime/hud and the other UI folders. Measure under live input too: a fake MUME feed (the
heartbeat smoke's kind) streaming prompts, room changes, chars and combat lines, UI owners per frame with and without
the feed, before and after; and the Log/transcript fed a burst of text. Coordinator's tour figures: quick_strip 0.008,
quick_buttons 0.004, console_panel 0.017 ms a long frame (fine); the Log under live text is unmeasured.

### 2026-12-10: measured (continuation worker)

Fake feed (headless, the whole HUD in a fight, us per frame): idle 7787 -> 551 (action rows 4067 -> 43, fight line 3067 -> 34).
Under a prompt every frame the repaints themselves dominated: a timing probe found InputBindings.chords_of scanning and
normalising every binding per key asked (hint_of 137 us, key_of 151 us; ~20 per fight-line repaint, 2 per cell). Indexed
once per lay: a row's repaint 2.1 ms -> 0.1 ms, the fight line's 4.1 -> 1.4 ms. Laptop tour (gpu, warm, second run, without
the index): action_buttons 5.61 -> 1.50 ms per long frame, target_bar 3.20 -> 0.77; total median frame 75.6 -> 62.5 ms.
Figures and probes: <storage>/perf/hud-1210/NOTES.md.
With the index (same tour, second run): action_buttons 0.19 and target_bar 0.17 ms per long frame; over the whole tour
action_buttons 0.43 s on the RAN line and target_bar below it (both under 1 s: the acceptance). Feed: under a prompt every
frame 9.3 -> 3.1 ms of HUD (rows 3.5 -> 0.3, fight line 4.4 -> 1.8); the Log fed 20 lines a frame 20.7 -> 10.0 ms in all.

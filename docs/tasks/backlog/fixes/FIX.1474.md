---
id: "FIX.1474"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "two captures of one list on one commit: every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0)", "scenario": "a capture of two views with a 240-frame wait between them logs the same hour at both shots"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "a capture of two views with a 240-frame wait between them logs the same hour at both shots"
deep_check: "two captures of one list on one commit (A, A'): every view max 0 or a scattered 1 step"
requests: []
dropped_requests: ["PERF.179"]
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track", "agent a9aaf3a4"]
landed: "107091d95c25 2026-12-22"
landed_work: "107091d95c25"
review: {"reviewer": "agent a86c5e0a (fresh, second look)", "model": "opus xhigh", "day": "2026-12-22", "sha": "1a4841ad4d", "verdict": "land", "check": ["capture_console_smoke"], "remaining": "ticket-2: the pinA/pinA2 capture proof (two captures of one list on one commit, max 0 or a scattered 1), run with FIX.1475 and FIX.1478 cherry-picked; 107091d95c after the review only deletes comment lines (lead-checked: 0 added lines)", "source": "<storage>/topics/shaders-1221/1474-review-r2.md", "topic": {}, "recorded_by": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "landed": "107091d95c25 2026-12-22"}
stage: "live"
stage_note: "Missing to close: the rest of the work: ticket-2: the pinA/pinA2 capture proof (two captures of one list on one commit, max 0 or a scattered 1), run with FIX.1475 and FIX.1478 cherry-picked; 107091d95c after the review only deletes comment lines (lead-checked: 0 added lines); a review of what landed (1 commit(s) with changes after the judged 1a4841ad4d) \u00b7 planned: scenario \u00b7 a capture of two views with a 240-frame wait between them logs the same hour at both shots; measurement \u00b7 two captures of one list on one commit: every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0)"
---

# FIX.1474 — Captures pin the world hour at every shot: the clock ran on after #hour, so each run lit each view at another hour
## Goal and scope

Request: the user, 2026-12-21 (workspace instructions, "Machine time"): "Turn of events, we have tokens, we dont have time or machine time. Not much at least. Be tripple careful with teh screenshots." Found by the second fresh review of the same-picture shader branches (<storage>/topics/shaders-1221/same-picture-review-r2.md, R1, 2026-12-22), checked by the Shaders track lead on run A's pictures.

What happens: tools/capture_console.gd runs `#hour 12.5` once after boot (tools/lib/capture_console.gd `_hour()` -> WorldClock.set_preview()). src/runtime/session/world_clock.gd `advance()` keeps the clock running in preview (60 s a game hour). At each shot under a fixed step (tools/lib/capture_console.gd, the shot after the 240-frame alignment) only the frame is pinned (shader TIME), then `lighting.advance(30)` x3 and `snap()` light the picture at whatever hour the clock has reached (MapLighting: the sun's direction from `clock.sun_arc()`, daylight, warmth, water light). The frame count at `#hour` and at each shot depends on boot and settle speed, which depends on machine load. Evidence, run A of PERF.179 (<storage>/topics/shaders-1221/179-shots/A, 2026-12-22 07:37, 34 views): shot frames 14400 to 28080; views 1-25 by day (mean luminance 56-125 of 255), 26-28 at sunset, 29-34 at night (mean 4-17): view 1 at about 12.9 h, view 34 at about 20.5 h.

Why it matters: a before/after capture compares two runs. Each run reaches each shot at another hour; by day the sun turns about 14 degrees an hour (one 240-frame step = 8 game minutes = about 1.8 degrees), so shading moves a step or two over broad areas and shadow edges move. Every "same picture" judgment at a 1-step threshold (the Shader session's rule of 2026-12-22) is then decided by load, not by the branch, and long lists end at night, where no 1-step change can show.

Outcome: a capture's light is a function of its set-up lines only. Under a fixed step, the console keeps the last `#hour` (and the moon it set) and pins the clock to it at every shot, after the frame alignment and before the light is advanced and snapped. A capture that wants time to pass sets `#hour` per view.

Constraints: tools only (the capture console); the game's clock in play is untouched. FEAT.381 (fixed-frame captures) stays whole. No change to what a picture shows at its set hour.

Fact and owner: the capture's world state at a shot (tools/lib/capture_console.gd); the clock stays src/runtime/session/world_clock.gd.

## Acceptance

- Under a fixed step, every shot is lit at the last `#hour` set (its reply names the hour it was taken at).
- Two captures of the same list on one commit agree on every view without far land or sea in view: max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0). Views with far land or sea also need FIX.1475 (the far land's own clock runs on the wall clock).
- A list longer than an hour of game time stays in daylight when `#hour` is a daylight hour.

## Validation

Fast: a capture of two views with a 240-frame wait between them logs the same hour at both shots. Deep: two captures of one list on one commit (A and A'): every view max 0 or a scattered 1 step.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the review's R1. The worker's class search found the far land's clock on the wall clock (game code): FIX.1475, so this ticket's comparison excludes far land and sea. PERF.179's, PERF.185's, PERF.191's and PERF.192's same-picture captures wait for it (cherry-picked onto their capture checkouts); capture B was held back unrun. Big Stabilization's ledge pictures are judged by eye (their reply), so they are not blocked.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: one worker (Opus, medium): the change in tools/lib/capture_console.gd, two reviews, then the A/A' proof on the test machine.
Blockers / unverified: whether set_preview() also pins the moon and season as the shot needs.

## Independent review 2026-12-22 · 1a4841ad4d · agent a86c5e0a (fresh, second look)

- reviewer: agent a86c5e0a (fresh, second look)
- model: opus xhigh
- day: 2026-12-22
- sha: 1a4841ad4d
- verdict: land
- check: capture_console_smoke
- remaining: ticket-2: the pinA/pinA2 capture proof (two captures of one list on one commit, max 0 or a scattered 1), run with FIX.1475 and FIX.1478 cherry-picked; 107091d95c after the review only deletes comment lines (lead-checked: 0 added lines)
- source: <storage>/topics/shaders-1221/1474-review-r2.md
- recorded_by: 6046e22c-8cfd-419c-b4c0-1a2dccc455f2

## Request link 2026-12-22

PERF.179 is only quoted: its pictures need this fix; no camera of its own (requests none. dropped PERF.179, which held camera unclear: the text of PERF.179 names FIX.1415; say whose request it is with task_index.py set PERF.179 --request=ID, or --drop-request=ID --note=WHY where it is only quoted)

## Note 2026-12-22

2026-12-22 23:45 coordinator: NOT on main. Merged into package h, then reverted out before it landed as efd2add370: capture_console_smoke '#discovery keeps the view and every character setting' red alone; first-parent bisect: first bad = merge of FIX.1474 (e95d44c037); 1478/1484/1493 build on it. The 'landed' line comes from old trailers and is wrong. Needs a new PLEASE LAND with new commits (Shader told).

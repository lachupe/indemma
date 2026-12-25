---
id: "PERF.221"
kind: "perf"
status: "needs-verification"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Standing still in Bree on the laptop, world.chimney_shaft, audio.beds, hud.hover_card and hud.ground_loot together take under 0.5 ms a frame, against about 1.6 ms on 2026-12-25"}
topic_plan: "self"
fast_check: "smokes that count the work of settled frames, red on the old source"
deep_check: "the laptop's long-frame record standing in Bree, before and after"
implementers: ["Performance", "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40", "indemma-fixer-a854f03b13262ff2d"]
landed: "defbcdfc3a0a 2026-12-25"
landed_work: "defbcdfc3a0a"
review: {"reviewer": "indemma-reviewer-ad119721781f1512e", "day": "2026-12-25", "sha": "defbcdfc3a0a", "verdict": "land", "check": ["chimney_shaft_smoke", "bed_player_smoke", "hover_card_smoke", "loot_dialog_smoke"], "remaining": "the measured number: world.chimney_shaft, audio.beds, hud.hover_card and hud.ground_loot standing in Bree on the laptop, under 0.5 ms against about 1.6 ms", "source": "<storage>/perf/idle-frame-1225/review221.md; a fresh subagent started by the Performance session, entered by that session", "topic": {}, "recorded_by": "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40", "landed": "defbcdfc3a0a 2026-12-25"}
stage: "live"
stage_note: "Missing to close: the rest of the work: the measured number: world.chimney_shaft, audio.beds, hud.hover_card and hud.ground_loot standing in Bree on the laptop, under 0.5 ms against about 1.6 ms; the measured number \u00b7 planned: scenario \u00b7 Standing still in Bree on the laptop, world.chimney_shaft, audio.beds, hud.hover_card and hud.ground_loot together take under 0.5 ms a frame, against about 1.6 ms on 2026-12-25"
---

# PERF.221 — Standing still, the chimney shaft, the ambient sound, the loot card and the hover card do their work again every frame
## Goal and scope

Request: the user, 2026-12-25: "on the laptop my issues were even entering the city the very first time. Everything lagged immensly."
Outcome: while nothing changed, the chimney shaft's search, the ambient sound's mix, the loot card's pick and the hover
card's pick are not repeated each frame, with the same picture, sound and cards. Not here: the corner grounds, the shader
warm-up's counting, the camera rig, PERF.220's three.
Depends on: PERF.220 (its resting pick becomes the one shared rule).
Constraints: none beyond AGENTS.md.

Fact and owner: none; no fact is decided here.

## Acceptance

- With an unchanged room, frame, origin and layout the chimney shaft is not searched again; a change shows in the same frame.
- The ambient mix is worked out again only when bed, daylight, sky, exposure or season differ; fades run as before.
- With a resting pointer and camera both cards pick at most ten times a second; a card still comes up and goes away as before.

## Validation

Smokes that count the work of settled frames, red on the old source, and that each input's change still does the work.

## Decisions and evidence

- Laptop, build 220527f020, 218 standing frames under 80 ms, means: world.chimney_shaft 0.55 ms, audio.beds 0.48,
  hud.hover_card 0.31, hud.ground_loot 0.30. The graphics card's median there is about 20 to 25 ms at scale 0.7, so work on
  the main thread alone cannot bring the frame under that (before PERF.216; to be read again).
- 188 of the 218 frames ran on a P core, and E-core frames were no slower: the kind of core is not the cause.

## Handoff / resume

Updated: 2026-12-25
Commit: none yet
Implemented: nothing yet
Validation: none yet
Next action: the fixer's three parts, then one fresh review
Blockers / unverified: the saving on the laptop

## Independent review 2026-12-25 · defbcdfc3a0a · indemma-reviewer-ad119721781f1512e

- reviewer: indemma-reviewer-ad119721781f1512e
- day: 2026-12-25
- sha: defbcdfc3a0a
- verdict: land
- check: chimney_shaft_smoke, bed_player_smoke, hover_card_smoke, loot_dialog_smoke
- remaining: the measured number: world.chimney_shaft, audio.beds, hud.hover_card and hud.ground_loot standing in Bree on the laptop, under 0.5 ms against about 1.6 ms
- source: <storage>/perf/idle-frame-1225/review221.md; a fresh subagent started by the Performance session, entered by that session
- recorded_by: bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40

## Review file 2026-12-25

The review and notes files under <storage>/perf/idle-frame-1225 went with <storage>/perf, deleted on the user's order on 2026-12-25. The recorded verdict (LAND), its judged commit, checks and what is left stand in this record.

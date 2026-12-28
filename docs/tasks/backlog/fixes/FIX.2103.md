---
id: "FIX.2103"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Moving a built-in command names the old key as silent and Reset as the way back; window, engine message and #unbind say built-in (keys_capture_smoke)"}
topic_plan: "self"
fast_check: "keys_capture_smoke"
deep_check: "quick_gate.sh --landing"
implementers: ["Bugfixing Ten 1227", "Sonnet worker fix-2103", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "9cbc7dae93c4 2026-12-28"
landed_work: "e8dffe2b7985"
review: {"reviewer": "Opus reviewer ae327460290f42766 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6aa5af2f2b91", "verdict": "land", "check": ["keys_capture_smoke"], "source": "storage/bugfixing-ten-1227/review.md, Round 3", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "9cbc7dae93c4 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2103 — Keys window: say that the old key is silent after a built-in command moves, and say built-in everywhere
## Goal and scope

Request: follow-up of FEAT.829 (the user, 2026-12-27: "Just add a binding on top, put a marker, that it is core or builtin"), found by its review.
Outcome: moving a built-in command to another key tells the player that the old key now does nothing and how to bring it back; the window and `#unbind` use one word, "built-in".

Fact and owner: src/runtime/hud/keys_dialog.gd

## Acceptance

- After a move the note names the old key as silent and "Reset" as the way back.
- The Reset button (keys_dialog.gd:294) and the engine's message (command_engine.gd:1174) say "built-in", not "shipped"; Reset does not claim "built-in again" where an included file holds the key.
- Raw-line saving over a built-in key gives the same note as the fields do.
- The smoke covers the Core and the Character profile apart, and a character line over a built-in key still asks.

## Validation

- check: keys_capture_smoke

## Decisions and evidence

- <storage>/log-blank-lines-1227/review-829.md

## Handoff / resume

Next action: free; start after FEAT.829 has landed.

## Independent review 2026-12-28 · 9cbc7dae93c4 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 9cbc7dae93c4
- verdict: land
- check: keys_capture_smoke
- remaining: the smoke has not run yet
- source: storage/bugfixing-ten-1227/review.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Independent review 2026-12-28 · 6aa5af2f2b91 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6aa5af2f2b91
- verdict: land
- check: keys_capture_smoke
- source: storage/bugfixing-ten-1227/review.md, Round 3
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

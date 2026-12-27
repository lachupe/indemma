---
id: "FIX.2103"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "in-progress"
branch: "fix/2103-keys-old-key-note-1227"
worktree: "fix-2103-1227"
stage_note: "Sonnet worker, led by session Bugfixing Ten 1227"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-2103-1227", "branch": "fix/2103-keys-old-key-note-1227", "started": "2026-12-27T22:55:47Z"}
verification: {"scenario": "Moving a built-in command names the old key as silent and Reset as the way back; window, engine message and #unbind say built-in (keys_capture_smoke)"}
topic_plan: "self"
fast_check: "keys_capture_smoke"
deep_check: "quick_gate.sh --landing"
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

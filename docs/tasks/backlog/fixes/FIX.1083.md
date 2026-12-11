---
id: "FIX.1083"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1083 — Death and a lost level never reach the notifications: 'You are dead' goes only to the log console
## Goal and scope

The user, 2026-12-11: "I lost the level, got you are dead message, but nothing landed in notifications, i think."

combat_states.gd emits dir.notice "You are dead."; session_controller.gd connects combat.notice only to
console.write_notice (the log), not to the notification list. Nothing in src/runtime handles MUME's level-loss line.
Find the notification list's one feed and route the character's own events (death, level lost, level gained, XP
lost) through it, from MUME's lines (data/ui message tables, the census of game messages), not from a new copy.

Fact and owner: to be named (`tools/facts.py who` the notification list's file).

## Acceptance

- "You are dead" and the level-loss line each put one entry in the notifications, with the time.
- A smoke feeds the death and level-loss lines and checks the notification list.

## Validation

Smoke; quick_gate.

## Decisions and evidence

The user's laptop game logs of 2026-12-11 (storage game-logs-1211) hold the real lines.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: find the notification feed and the level-loss line
Blockers / unverified: none

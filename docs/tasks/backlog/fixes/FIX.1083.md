---
id: "FIX.1083"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "6f2c56d3c990 2026-12-11"
asked_user: "2026-12-16 6f2c56d3c990 bc89e90a38664f88 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
branch: "fix/1083-death-notice"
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
Commit: branch fix/1083-death-notice
Implemented: CharMoments (facts char.moment) turns MMapper's death event and MUME's level and experience figures into
change notices with their time (place-table class `event`); CharVitals.level() takes MMapper.Char.Level too; an
experience fall asks for the level at once. Smoke tests/char_moments_smoke.gd feeds the 2026-12-11 death.
Unverified: live look; the level-lost line comes with MUME's info MMXP reply (5 s after the line in the log), not the line.
Validation: none
Next action: find the notification feed and the level-loss line
Blockers / unverified: none

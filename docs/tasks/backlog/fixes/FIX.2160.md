---
id: "FIX.2160"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2160 — Roofs are borrowed through underground passages: Seer's Lodging (117687) in Bree gets a stone roof from the crypt below it
## Goal and scope

Request: found by the independent review of FIX.2139 on 28 Dec 2026, not reported by a player.
Outcome: a building takes no roof from a room reached through an underground passage or crypt.
Cause as read: roof_plan() in tools/readings_materials.py (about line 1087) has a walk of its own and did not get the cut of FIX.2139. Seer's Lodging (117687) in Bree gets a stone roof from the crypt below.
The same cut there would change 23 roofs, 9 of them INDOORS: read each against its words before the rule changes. Use the one rule of FIX.2139, no second one.

## Acceptance

- 117687 takes no roof from the crypt; every roof that changes is listed with its room's words, none against them.

## Validation

Checks: test_readings_materials.py with a made-up house over a crypt. Shows in the game after a bake.

## Decisions and evidence

Also left by FIX.2139: Folko's house in the Shire (123206, 123207) still takes stone from the Michel Delving street through a tunnel, because its rooms are not marked as indoors. Counting city rooms too would change only these two, but gives 123206 living rock, which is no better.
Review: storage/bugfixing-ten-1228/review-2139.md on the laptop.

## Handoff / resume

Updated: 2026-12-28 (CET)
Implemented: nothing
Next action: pick up after FIX.2139 has landed

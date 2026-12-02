---
id: "FIX.550"
kind: "fix"
status: "open"
priority: "P2"
area: "bake/pits"
renamed_from: []
owner: "unassigned"
stage: "fixing"
stage_note: "verification 2026-12-01: failed, see the record"
---

# FIX.550 — High Ledge 8604: an unsaid closed hollow 5.7 deep after the trivial-1115 map edits
## Goal and scope

The release bake's verify (bake/verify.py verify_pits, bake/pits.py) fails on one unsaid closed hollow near High Ledge 8604:
at (448.5, -41.25), depth 5.7, below PIT_DEPTH 2.5 under its spill level, and no room's words there state a wall or a drop.
It showed in the packages m1115i, m1115ao and m1115ap on 2026-11-15, each time with mapedit/trivial-1115 in the package,
and not in packages without it (ThinkPad coordinator's notes in FROM-LAPTOP.md). trivial-1115 holds six map edits
(MAPEDIT.230, 255, 390, 393, 527, 557); which one makes the hollow is not known. MAPEDIT.557's raised heights
(two rooms 4.6 -> 9.2 and 2.3 -> 4.6) and the turned-down instances of 390/393 are the first suspects.

The user, 2026-11-17: file a ticket for the High Ledge and land trivial-1115 if it is otherwise ready.

## Acceptance

- A release bake with trivial-1115 on main has no unsaid hollow near 8604 (verify "pits": 0 unsaid), or the hollow is
  justified by the rooms' own words.
- The six map edits keep the look the user asked for.

## Validation

`python3 bake/pits.py data/world` after a bake (exit 1 when any hollow is unsaid); the release bake's verify.

## Decisions and evidence

Filed by the desktop coordinator while landing trivial-1115 (merge of origin/main 8c4bed763).

## Handoff / resume

Updated: 2026-11-17 Europe/Berlin
Commit: mapedit/trivial-1115
Implemented: nothing yet
Validation: none
Next action: find which of the six edits makes the hollow (bake/pits.py on a bake of main + each), fix it at its source.
Blockers / unverified: whether the hollow still forms on today's main is not known.

Capture rooms: 8604, 1115

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: the 8604 pictures show a snowy ridge with no visible deep hollow, but a 5.7 deep pit at one point can't be judged from these views, and the handoff says nothing was implemented. An olive smooth landform sticks out through the rock in the overview.

Look at: bake/verify.py verify_pits on main's bake near (448.5, -41.25); the olive patch above 8604. 1115 is the trivial-1115 branch date, not a room.

Pictures:

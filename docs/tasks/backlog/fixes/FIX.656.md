---
id: "FIX.656"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.656 — A cave room whose name says cave is rock, never a people's kit walls
## Goal and scope

The user, 2026-11-26, on 116341 A Secret Cave (CAVERN, space:a-secret-cave), drawn built with the Mannish kit of its culture: "Name wins: rock". The rule for the whole map: a cave-type room (CAVERN or TUNNEL) whose name says cave is drawn as the cave shell's rock, never with a people's kit walls (the FIX.476 class, words against culture).

## Acceptance

- 116341 and every room like it drawn as shell rock; a rule test; the count of rooms that change listed in the hand-over.

## Validation

Pictures of 116341 and a few others the change lists.

## Decisions and evidence

The user's answer 2026-11-26 (question asked by the Coordinator). An ADR records it in the same landing.

## Handoff / resume

Sent to Cave for fix/shell-built-overlap (package s1125u).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 6a6026ea9 (2026-11-26) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Landed 6a6026ea9 (2026-11-26) names it; nothing reopened it; a picture of the cave shell is left.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: ticket note: landed 6a6026ea9 (2026-11-26) names it; nothing reopened it.

---
id: "FIX.1579"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "stairs_smoke passes with every rope ladder in a room that names a tree measured against the trunk"}
topic_plan: "self"
fast_check: "stairs_smoke"
deep_check: "landing gate"
---

# FIX.1579 — Rope ladder up in Golden Wood room 21570 runs into a tree (stairs_smoke red on main)
## Goal and scope

Request: from the full suite red on main 2026-12-23 (board 398f74604f84): "Room 21570 (Golden Wood) rope_ladder up ... into the prop tree".
Outcome: the stairs check judges a way up beside a tree by the tree's trunk, as the game does; no change to the map or the client.
Depends on: none
Constraints: ADR 0506 (ways up and down); principle 2 (tests guard rules, not map state)

Fact and owner: what a standing tree blocks, `TreeStand.solid_of`; no new fact

## Acceptance

- `stairs_smoke` passes on the current map with 21570's ladder measured, and no room is excepted by its number.
- Every rope or rope ladder up in a room that names a tree is measured, and each one is clear of the trunk.
- A way that stands in a tree's trunk still fails the check.

## Validation

Fast and deep: `stairs_smoke` (its made-up tree and the map's own rope ladders).

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Red on main 2026-12-23

Test: tests/stairs_smoke.gd. Main c63e3ed04 (source A: full suite, rented machine, session c330392c, board 398f74604f84) and main 0206afb274 (source B: map tier, arch, coordinator). Failing line: 'Room 21570 (Golden Wood) rope_ladder up FOREST: walls inf props 0.00 spots 6.33 top 4.50 bottom 0.00 into the prop tree'. In game terms: the rope ladder going up in room 21570 runs into a tree. Related: FIX.383 (stairs_smoke pins; says none left).

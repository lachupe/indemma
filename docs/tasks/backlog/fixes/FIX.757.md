---
id: "FIX.757"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
branch: "fix/stabilize-1201"
stage_note: "no room to photograph; tests/code on main, nothing to look at: tick Done (shots-no-room-verdicts-1201)"
proven: "2ee3a12a30ec 2026-12-02 badges_smoke"
---

# FIX.757 — badges_smoke red on main: it still expects the mood pill's one-click swap that FEAT.409 replaced by the menu
## Goal and scope

badges_smoke red on main 8aab442da ("a real click on the pill swaps the mood after the wait: []", "a real second click
while it waits is not sent", "from wimpy a click goes to aggressive: []"), seen by the coordinator 2026-12-01. First bad
commit 194a88670 (FEAT.409/413, 2026-11-29: "One click on the mood opens every mood in all layouts (the old swap is
gone)"): the pill changed as meant and the smoke still asserted the old swap. The test was stale, the pill is right.
Owned: tests/badges_smoke.gd.

## Acceptance

- badges_smoke asserts the pill's rule now: one real click opens the menu of the moods and sends nothing; a right
  click and a double click do the same; a choice sends that mood and waits.

## Validation

`./run.sh --quiet --headless --script tests/badges_smoke.gd`: ok, 166 checks, on fix/stabilize-1201.

## Decisions and evidence

The three swap checks are replaced by one: a click opens the menu and sends nothing (FEAT.409's words).

## Handoff / resume

Updated: 2026-12-01 CET
Commit: fix/stabilize-1201
Implemented: the stale swap checks replaced.
Validation: badges_smoke passes.
Next action: land.
Blockers / unverified: none

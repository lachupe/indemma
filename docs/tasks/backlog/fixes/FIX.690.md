---
id: "FIX.690"
kind: "fix"
status: "done"
priority: "P2"
area: "rooms/doors"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.690 — doors_smoke: three lid/slab checks fail on main (cloth lid at 120, seamless door 140, one-sided secret 160)
## Goal and scope

`tests/doors_smoke.gd` has three checks that fail on main. Seen on 2026-11-28 at e9a8052ea, before and after
FEAT.400, which does not touch door drawing. doors_smoke is not in the quick gate's set, so nothing caught it:

- "The way down from 120 is closed by a lid of cloth with no rails: <null>, 0 meshes"
- "The seamless door is a slab of the wall with no frame from 140: <Object#null>"
- "The one-sided secret is a slab of the wall from 160"

In all three the door piece is not found at all (null), so this is likely a lookup or naming change in how
doors are drawn since the test was written (bake decides door look, ADR on door looks), not a wrong look.

## Acceptance

- Find the cause: either the drawing lost these doors (a real bug, fix it), or the test looks them up the old way.
  If it is the old way, rewrite the lookup against today's API, or delete the checks if the rule they guard is
  covered elsewhere (principle: outdated tests are removed, not repaired).
- doors_smoke passes on its own.

## Validation

`./run.sh --headless --script tests/doors_smoke.gd`, then quick_gate.

## Decisions and evidence

- Reported by the FEAT.400 worker; filed at the coordinator's request.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: tests/doors_smoke.gd reworked (876741b0b1, 7896a22ce6), now tier fast; not rerun

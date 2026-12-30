---
id: "FIX.2222"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2222 — A flat black square lies in the Ingrove room 9548 (stone_blocks prop, material lane-a)
## Goal and scope

Request: found by the worker on FIX.2167 (logs inside the houses of Ingrove), 28 Dec, on pictures of 9548.
Outcome: no flat black square lies on the paving of 9548.
Measured: a `stone_blocks` prop mesh with material `lane-a` and meta `floor_clear_lift`, box at (7800, 0, 477.5), size (16, 0.05, 5). The square goes when that node is hidden. A like square was seen in 9569 west and is not examined.
Not known: why that piece draws black.

## Acceptance

- 9548 north and 9569 west show no black square on the ground.
- The cause is named; other lane pieces with the same fault are counted.

## Validation

A test red before the cure (chosen with the cause), and pictures of 9548 north and 9569 west.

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

## Note 2026-12-31

31 Dec, from above at noon on world-dbe85e8a: no black square seen near 9548 or 9569; the dark bear shape in the paving is drawn. The ticket's own views (9548 north, 9569 west, from the eyes) are still to be taken.

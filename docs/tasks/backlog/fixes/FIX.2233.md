---
id: "FIX.2233"
kind: "fix"
status: "superseded"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Hardening"
closed: "2026-12-28"
superseded_by: "FIX.1935"
---

# FIX.2233 — A fifth of the orc gate model's faces are wound inside out
## Goal and scope

Request: found by the Bugfixing session, 2026-12-28, while curing the wall models of Men (FIX.1469).
Outcome: every face of assets/wallkits/orcish/gate.glb shows from its outside.
Measured: 1348 of its 7034 triangles are wound inward. The game does not draw back faces, so they are holes or see-through spots.
Not looked at in the game yet. The other wall kits are listed in storage/topics/bugfixing-1224b/1469-findings.md.
The model lives in the private store: changing it needs the user's yes for a store push.

## Acceptance

- The kit culling test (tests/test_wall_kit_culling.py) covers the orc gate and passes.
- A picture of an orc gate from both sides shows no hole.

## Validation

test_wall_kit_culling.py, red before; two pictures.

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

## Superseded 2026-12-28 by FIX.1935

the same fault of the orc gate model, filed twice

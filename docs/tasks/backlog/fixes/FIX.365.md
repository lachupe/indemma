---
id: "FIX.365"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.365 — The land code (room_planes, planes_faces) depends on Python's hash seed; make it order-independent
## Goal and scope

The land code (`bake/room_planes.py`, `bake/planes_faces.py`) gives the same result only under PYTHONHASHSEED=0:
`planes_faces.py` asserts the pin, and every bake entry sets it. Make the code order-independent (sort where a set or dict
of unordered keys is walked) so the seed no longer matters. It may move bake bytes, so it needs its own trial.
Found by the test audit (2026-11-03); `tools/py_tests.sh` now gives the tests that skip without the seed the bake's seed.

## Acceptance

- The land code's output is identical under several different hash seeds.
- Any change to the bake's bytes is trialled and accepted before landing; then the pin and the runner's seed can go.

## Validation

A bake trial; tests/test_shores.py and tests/test_updown_steps.py under a random seed.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

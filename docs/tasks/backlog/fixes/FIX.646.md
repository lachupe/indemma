---
id: "FIX.646"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.646 — Cave in the Cliff 13237: an opening in its shell wall towards the river (FIX.636 inside)
## Goal and scope

Follow-up of FIX.636 (Fable's placement, point 5), for the Cave session. 13237 Cave in the Cliff, entered by a way up from 12721 River
Glanduin, "looks out over the valley through which the river" runs: its shell wall towards the river (west) should have the matching
opening, so that inside one sees the valley through the mouth one came in by, not a closed wall or a shaft landing.

## Acceptance

- Inside 13237 the wall towards the river opens where the bank mouth stands outside; no shaft or stair landing left inside.

## Validation

Capture 13237 eyes towards the west after the change.

Named checks: tests/test_cave_shell_ways.py covers the shell's way openings; a new test: test_cave_shell_mouth_opposite.py (to be written by the fix: the shell wall towards the outside bank opens where the mouth stands outside).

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

## Capture

Capture rooms: 13237
Look from the east at the west wall of the cave, towards the river.

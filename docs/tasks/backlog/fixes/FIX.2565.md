---
id: "FIX.2565"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2565 — Dying and incapacitated animals stand on their feet: their lying pose borrows a standing clip
## Goal and scope

Request: "Bug: dying and probably incapacitated mobs still stand on their feed on the screen." (the user, 2027-01-02, after a play session on arch)
Outcome: An animal MUME calls incapacitated, mortally wounded or stunned lies on the ground. A body without a lying clip no longer borrows a standing one for it; it falls by its own death clip and lies on its last frame, and a body without any death clip tips over as before.
Depends on: none
Constraints: MUME's position word decides who is down; a fighting animal in bad health keeps standing.

Fact and owner: none new

## Acceptance

- A wolf, boar or cow set to incapacitated goes down and lies still; standing again, it gets up.
- A body with a real lying clip looks as before; a silhouette without clips still tips over.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

The pose "down" fell back through sleep and rest to "sit", which these models answer with a standing clip (Idle_2_HeadLow, Idle_Headlow), so BodyFade.can_lie() said yes and the figure never fell. Session log of 2027-01-02: a boar at 11:18:26, wolves at 11:16:53, 11:22:12 and 11:22:46. In the reported picture the bull was "Awful" but MUME still had it fighting.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

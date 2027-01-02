---
id: "FIX.2566"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2566 — A bashed cow, boar or wolf tips over stiffly: no fall is played although the body has one
## Goal and scope

Request: "Cows lack proper bashed animation, they just flat drop to the ground." (the user, 2027-01-02)
Outcome: A bashed animal without a knockdown or lying clip falls by its own death clip, stays down on its last frame, and gets up by the clip played backwards.
Depends on: none
Constraints: No new animation is made; a body that can lie by a clip of its own keeps its fall.

Fact and owner: none new

## Acceptance

- A bashed cow, boar or wolf plays a fall rather than turning stiffly onto its side.
- When the bash wears off it gets up.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

With no clip for "bashed", BodyFade.topple() rolled the whole model over in 0.45 s, though these models carry a Death clip.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

---
id: "FIX.2545"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2545 — The ceiling opening over a stair reads as a black hole with a pale strip (3863)
## Goal and scope

Request: FIX.2533, fault list of 2027-01-02: "3863: black hole in the ceiling above the winding stair".
Outcome: the opening over a stair reads as a dim stairwell.
Fact and owner: the ceiling shaft: src/runtime/rooms/ceiling_shaft.gd

## Acceptance

- In 3863 the opening over the winding stair reads as a stairwell going up, not as a hole.
- The walls of the opening look like the walls of the room, with no bright strip.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

Cause (read in code, not yet run): the opening is a shaft 1.3 high whose walls fade to 6 % brightness when every room above is roofed (commit 15c5398433, 2027-01-01, made on purpose), and whose foot is drawn in the ceiling board colour times 1.2, paler than the wall stone. Up to 964 rooms share it. The dark top is a choice of that commit: the foot colour can be fixed alone, the darkness needs the user's word. Runtime only, no bake.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Decision of the user 2027-01-02

The user, 2027-01-02, asked "How should the stair opening in the ceiling of 3863 look?": "Dim, not black. Soften the opening and fix the pale strip beside it". (Relayed by the lead session of the bug fixing track.) For 3863 this replaces the dark opening of 2027-01-01. That one came from two commits of FEAT.897, 4ea791f8d0 and 15c5398433; no ticket or ADR was found that holds it as a choice of the user or as a rule, so no ADR changes. The user spoke about 3863 only; the other rooms under the same rule wait for an answer.

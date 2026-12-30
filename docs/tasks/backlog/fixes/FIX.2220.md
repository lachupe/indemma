---
id: "FIX.2220"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2220 — 32 houses show a door on a hidden, covered way before the player finds it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Cause and way to fix

A house must show no door on a way that is hidden and covered until the player finds it. 8 outer homes and 24 world houses on main break this in discovery mode (read from built data, not yet seen in the engine); the room list is kept outside the repository, in storage/topics/house-kit-1228/SMALL-PLACES.md. One mechanism: the generator writes a shut wall twin for that bay, keyed by way, as beorn_hall.shut_twins does; shut_bays swaps it in for outer homes and world houses; portal_fits judges the unswapped plan; the space's rebuild signature includes concealment, so the door appears when found; porch lantern and step follow. The 21 houses that are whole models need a kit plan with such twins first. Openly described ways (covered: false) keep their door.

## Decisions and evidence

30 Dec 20:05, House kit: slice 1 (11 houses with kit plans) built, client half on fix/2220-quiet-house-walls-1230 @ a9247223f5, unrun in the engine; the regenerated plans are bake input and go with the bake after bake1230e (storage/topics/house-kit-1228/NEXT-BAKE-AFTER-1230E.md). Slice 1b: two hull-built houses need an infill. Slice 2: the whole models.

## Note 2026-12-31

31 Dec: engine tests of 9cc2f38891 on the rented machine: 14 of 17 pass; the 3 red ones fail the same way on main dd87acf460, so none is this branch's. Pictures ordered (hk-quiet-shots).

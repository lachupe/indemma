---
id: "FIX.2521"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The west end of the ledge is closed in Rivendell's make, with its way out free"}
topic_plan: "self"
fast_check: "tests/test_wall_owners.py"
deep_check: "A view of 111185 west on the next baked world"
---

# FIX.2521 — 111185 west: a Rivendell wall on the ledge that no house owns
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

## Note 2027-01-01

The bays of the room's own Rivendell wall round the way west were laid on purpose in the shared bake, because the town rule's field wall stood off the slope. The side is a way out to open land and no roofed room stands behind it, so the census finds no owner. Player sees a short carved wall with a doorway at the end of the ledge. Mend with the next bake: the carved trellis the hand row names, with the way left free, or an owner for a wall a hand row asks for. Red until then: test_wall_owners.

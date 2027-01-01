---
id: "FIX.2527"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.2527 — A canyon's bed keeps the tile's height where a later cliff is laid over it (87 points stand over 1 steeper than in either land)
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

Review 421 (1 Jan 2027), measured on bake0101b's kept lands: bake/planes/abrupt_face.py:302 puts the beds back at the tile's height also where a later cliff has been laid over them. 346 held bed points stand more than 1 off the later land (263 of a canyon's bed, 83 others), the same in the landed bake and in the next one; 87 of them stand over 1 steeper than in either land, e.g. fine point (1903, 6509). With it: the put-back still raises walked land within 2.5 cells of water at 17 points in 8 rooms, the most 2.1 at room 14678 (landed: 42 points in 18 rooms), against the user's rule that land in the valley stays the same or goes down; what later passes make of them is not measured. A crest's strip follows the later cliff since FEAT.643; a bed does not, because its level is stated. To settle: which of the two states the height there, bed or cliff.

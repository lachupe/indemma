---
id: "FIX.2250"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2250 — Read but not drawn: ruined, worn and forgotten rooms, cave floors, marble and brick walls get what their words say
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

## Second round

fix/read-but-not-drawn-1229 @ 8f96d2265d holds the parts branch and integration/house-kit-bake-1229a. All nine review points and five decisions done; table of 60 rooms in the hand-back, before and after of the tie rows in storage/topics/old-kits-1229/TIE-ROWS.tsv. Left: the Rivendell ruin pieces fail their test, a short second review, then the bake branch.

## Merged and run ordered

fix/read-but-not-drawn-1229 @ 98eba3284e: dressed black stone for ten rooms (119775, 119779-81, 119787, 17479-82, 60228), closed and textured Rivendell ruin pieces. Run hk-parts4: imports, stand-ins, 13 pictures.

## Second review

98eba3284e: FIX FIRST (storage/topics/old-kits-1229/REVIEW-READINGS-2.md). Main fault: rooms that are only called abandoned, forgotten or defiled got worn walls (137 rooms); 17 houses split; the black crypt in Dunland wears four kits. Old kit sides left 3,665 of 6,834: dwarven 3,108, natural cave rock 552, single 5. Nothing found that still places rooms by the retired layout.

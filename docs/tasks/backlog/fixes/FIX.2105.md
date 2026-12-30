---
id: "FIX.2105"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2105 — Rocks west of the old mountain hut (8558) bake about 1.56 times bigger and reach to its roof edge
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

## Found in the nb3-1227 landing, 2026-12-27

test_outer_crowns (test_the_outer_homes_fit_their_ways_door_sides_and_sites) says 'rock stands in it' for space:an-old-mountain-hut, door at the west side of 8558. In the released world (049c22b380) the rocks at local along -5.09 and -6.46 have half widths 0.70 and 0.985; in the nb3 bake they are 1.09 and 1.54, and one more rock stands at -5.84/1.78. The nearest reaches to about 0.4 short of the body side. Cause not looked at. The user's answer: "Land with it. Park that one test, file a ticket, fix the boulder next bake". The test is skipped on the bake branch until this is fixed; remove the skip with the fix.

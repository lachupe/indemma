---
id: "FIX.2581"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2581 — The fosse round Caras Galadhon is drawn from its water's underside, pale and see-through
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

## Cause as read, 2027-01-02

Found by bugs-lorien while drawing FIX.2538; filed on the lead session's word. CityBatches.stream() (src/runtime/world/city_batches.gd) lays each strip's triangles so that their underside faces up, for a line that runs west to east, so the water shader takes its not-FRONT_FACING branch: a paler colour and 0.6 opacity in place of 0.9 to 0.97. CityBatches.river() uses the same order, so the far river is to be checked too. Seen: the fosse's bed shows brown through the water in storage/topics/bugfix-0102/lorien/outlet/shots/before-outside.png. NOT yet proved: the next trial run of FIX.2538 draws the fosse as it is (trial-*) and turned (fosse-*). Wanted: the top side of every water sheet of the city faces up, held by a rule test on the triangles of every sheet. No bake. It changes the look of the whole fosse. Not in the branch of FIX.2538.

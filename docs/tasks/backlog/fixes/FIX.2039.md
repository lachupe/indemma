---
id: "FIX.2039"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2039 — The feature catalogue guesses up or down from its own word lists: at least 39 walls go against the sides reading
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

## Found while doing FIX.1940

2026-12-27, session water-course. tools/feature_catalogue.py (SAYS_DOWN, SAYS_UP, STRONG_DOWN, way_in()) decides up or down for cliffs and walls by words, as bake/side_plan/side_facts.py did until FIX.1940 (fix/river-land-1227 @ dcee646f1d, side_facts.sense_of()). At least 39 of its walls go the other way from the stored sides reading; look first at 118277 east and 16413 south. Its results are read by bake/planes/land_features.py and bake/inputs/room_reading.py. Wanted: the sides reading decides, words only where it says nothing, from the same function as FIX.1940; every changed side judged from the room's words. Start after FIX.1940 has landed.

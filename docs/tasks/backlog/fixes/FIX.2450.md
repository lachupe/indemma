---
id: "FIX.2450"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2450 — Four map tests red on main after the bake of 30 Dec: a way face without an owner (101335 south), walls round a tower's doorways, two hidden ways with a bare doorway (119251 east, 17342 south), fruit on the jewel tree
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

## Note 2026-12-31

Found by House kit 31 Dec on main dd87acf460 (scratch/hk-main-base-1231, rented; log <storage>/jobs/hk-main-base.log). way_object_rows_smoke: 101335:south|104099:north has no owner for one face. tower_found_doors_smoke: no wall round three doorways (0,-1,-7.75), (0,4.2,-7.75), (-5,2,-7.75); the rule is from 0f29944580. hidden_way_other_room_smoke: 119251 east and 17342 south, two of the five ways FIX.2143 changed (8c79174a27), so look there first. dwarven_hall_smoke: fruit on bmh_stone_jewel_tree. buildings_smoke is FIX.2031 and FIX.2413, not here.

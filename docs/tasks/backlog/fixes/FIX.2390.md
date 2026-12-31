---
id: "FIX.2390"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The seven named smokes end green on the baked map"}
topic_plan: "self"
fast_check: "the seven named smokes"
deep_check: "landing gate map tier"
landed: "9b8aab167d1d 2026-12-30"
landed_work: "e8766e741776"
implementers: ["927ad807-151c-5fc8-8bcf-b5815dc2ebac"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7905a77fa8", "verdict": "land", "check": ["cover_house_floor_smoke", "face_rows_smoke", "instance_cache_smoke", "warm_held_smoke"], "source": "<storage>/topics/bugfixing-1230/review-357.md", "landed": "9b8aab167d1d 2026-12-30", "held_by": ["Reviews (Antigravity)"], "answers": "Closing review 357 LAND/CLOSE on main 7905a77fa8 for the 6 smokes (side_kit_draw.gd rock-skin warming, warm_kinds.json, cover_house_floor/face_rows/instance_cache/entrance_position); props_smoke room 21851 is split to open ticket FIX.2360 and noted on FIX.2390.", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2390 — Map test reds after 0.6.0, no bake: stale tests and warm-up list (instance_cache, stairs, cover_house_floor, entrance_position, face_rows, props, warm_held)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- instance_cache, cover_house_floor, entrance_position, face_rows, props and warm_held smokes end green on the baked map without a bake, or the failing check is deleted as outdated; a real fault is reported instead (stairs moved to FIX.2402).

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

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: hold
- check: warm_held_smoke
- source: <storage>/topics/bugfixing-1230/review-357.md
- holders: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-31

Of the seven smokes only props_smoke may still be red, by one check, room 21851 without a tree of its own; that fault has its own ticket, FIX.2360 (FIX.2416 was folded into it). What is left here is the other six.

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: land
- check: cover_house_floor_smoke, face_rows_smoke, instance_cache_smoke, warm_held_smoke
- source: <storage>/topics/bugfixing-1230/review-357.md
- held_by: Reviews (Antigravity)
- answers: Closing review 357 LAND/CLOSE on main 7905a77fa8 for the 6 smokes (side_kit_draw.gd rock-skin warming, warm_kinds.json, cover_house_floor/face_rows/instance_cache/entrance_position); props_smoke room 21851 is split to open ticket FIX.2360 and noted on FIX.2390.
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

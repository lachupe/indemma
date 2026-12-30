---
id: "FIX.2393"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "big_places, map_smoke, hut_frontage, hand_lines_fresh and readings_places smokes on a bake of the branch; pass=all five pass"}
topic_plan: "self"
fast_check: "tests.test_place_by_hand"
deep_check: "map-smokes"
implementers: ["927ad807-151c-5fc8-8bcf-b5815dc2ebac"]
landed: "02b6a92d350c 2026-12-30"
landed_work: "f7c24ad7c9ea"
review: {"reviewer": "indemma-reviewer", "model": "claude-sonnet-5-6", "day": "2026-12-30", "sha": "f7c24ad7c9ea", "verdict": "land", "check": ["test_place_by_hand.py"], "remaining": "map smokes (big_places, map_smoke, hut_frontage, hand_lines_fresh, readings_places) unrun until the branch bakes; bruinen_shift.json still states the removed map:7972 line", "source": "subagent review before the bake, 2026-12-30: hand removals, hut evidence, Cold Entryway sky and place_by_hand fix checked; 96 tests OK (test_place_by_hand, test_readings_places, test_place_readings_apply); no bake rule broken", "topic": {}, "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "landed": "02b6a92d350c 2026-12-30"}
stage: "live"
stage_note: "Missing to close: the rest of the work: map smokes (big_places, map_smoke, hut_frontage, hand_lines_fresh, readings_places) unrun until the branch bakes; bruinen_shift.json still states the removed map:7972 line \u00b7 planned: scenario \u00b7 big_places, map_smoke, hut_frontage, hand_lines_fresh and readings_places smokes on a bake of the branch; pass=all five pass"
---

# FIX.2393 — Map test reds after 0.6.0, next bake: stale layout record 119840, a hut evidence text, a hand line frame, Cold Entryway masonry (big_places, map_smoke, hut_frontage, hand_lines_fresh, readings_places)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The baked map's layout warns of no space whose every room is a smaller space's, and a forced spec apply puts back no line a hand removed.
- The hut of Master Road keeps evidence that quotes its own room.
- No shipped hand line is made for another frame than the one its room is drawn in.
- Every room the place readings give a masonry stands under the ground.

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

## Independent review 2026-12-30 · f7c24ad7c9ea · indemma-reviewer

- reviewer: indemma-reviewer
- model: claude-sonnet-5-6
- day: 2026-12-30
- sha: f7c24ad7c9ea
- verdict: land
- check: test_place_by_hand.py
- remaining: map smokes (big_places, map_smoke, hut_frontage, hand_lines_fresh, readings_places) unrun until the branch bakes; bruinen_shift.json still states the removed map:7972 line
- source: subagent review before the bake, 2026-12-30: hand removals, hut evidence, Cold Entryway sky and place_by_hand fix checked; 96 tests OK (test_place_by_hand, test_readings_places, test_place_readings_apply); no bake rule broken
- recorded_by: 927ad807-151c-5fc8-8bcf-b5815dc2ebac

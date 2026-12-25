---
id: "FIX.1527"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "In the world bake2 makes, the floor of 93651 is its slab's, about 2.10, not the river bed's 0.28; height_invariants_smoke is green on that world"}
topic_plan: "self"
fast_check: "tests/test_layout_land_ground.py"
deep_check: "height_invariants_smoke and ground_height_smoke on the baked world"
landed: "6b677f5919f8 2026-12-23"
review: {"reviewer": "Fresh reader of the slab fact (Bake workers, laptop)", "model": "opus", "day": "2026-12-22", "sha": "6b677f5919", "verdict": "land", "check": ["test_layout_land_ground.py", "ground_height_smoke"], "measured": "ground_height_smoke and 8 modules green on the merged branch; DeepSeek's LAND AFTER the GDScript copy is met by this commit", "remaining": "the floor of 93651 in the next baked world", "source": "<storage>/bake-review-1221/checks/slab/REVIEW.md", "topic": {}, "recorded_by": "unregistered", "landed": "6b677f5919f8 2026-12-23"}
track: "House kit track"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1527 — The sentry house 93651 of Tharbad stands on the river bed: the layout does not read its slab floor
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In the baked world the floor of 93651 is its slab's, about 2.10, not the river bed's 0.28 (heights in the world's records; height_invariants_smoke, red for this room before the bake, is green).
- No other room's floor moves by this rule.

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

## Review and what is left

Reviewed on 2026-12-22 (<storage>/bake-review-1221/checks/review/REVIEW-slab.md) at 36c94a23c8: the moved code is the same, the place in baked_floor() is right, only 93651 changes; on today's baked world its floor is now 2.10, its plate's, before 0.28. The game reads the baked record, so it is right with the next bake. Left: the GDScript twin of the rule (src/shared/map/height/ground_height.gd baked_floor(), used only by the layout of tools and tests, tools/found_gd) still reads the river bed for this room.

## One fact for the slab

2026-12-22 20:03, Bake session: the rest the review asked for is fix/slab-floor-one-fact-1222 @ 6b677f5919 (bake after the next). The bake writes plates[].slab once; both baked_floor() and all checks read it. Fresh reader on the laptop: LAND (<storage>/bake-review-1221/checks/slab/REVIEW.md). 8 of 9 Python modules green, facts and ruff clean; test_bake_folders red only for a model file missing in the scratch checkout. Still owed: tests/ground_height_smoke.gd, gdlint, test_bake_folders in a full worktree.

## Independent review 2026-12-22 · 6b677f5919 · Fresh reader of the slab fact (Bake workers, laptop)

- reviewer: Fresh reader of the slab fact (Bake workers, laptop)
- model: opus
- day: 2026-12-22
- sha: 6b677f5919
- verdict: land
- check: test_layout_land_ground.py, ground_height_smoke
- measured: ground_height_smoke and 8 modules green on the merged branch; DeepSeek's LAND AFTER the GDScript copy is met by this commit
- remaining: the floor of 93651 in the next baked world
- source: <storage>/bake-review-1221/checks/slab/REVIEW.md
- recorded_by: unregistered

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

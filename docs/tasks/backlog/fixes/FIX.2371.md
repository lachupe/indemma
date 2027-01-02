---
id: "FIX.2371"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "Every test the ticket names passes on main or has its own ticket"}
topic_plan: "self"
fast_check: "the named smokes and Python tests"
deep_check: "nightly run on main"
landed: "3c6f2b652e24 2027-01-02"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "indemma-reviewer-large (review round 0102, fresh read-only agent)", "model": "opus", "day": "2027-01-02", "sha": "c625f2ff3c", "verdict": "land", "check": ["test_door_fit.py", "test_side_small.py", "test_place_walls.py", "test_fornost_small.py", "props_smoke", "warm_held_smoke", "warm_kinds_smoke", "hand_edits_hold_smoke"], "remaining": "none", "source": "<storage>/topics/reviews-0102/review-live-six.md", "landed": "3c6f2b652e24 2027-01-02", "held_by": ["indemma-reviewer-large (review round 0102, fresh read-only agent)"], "answers": "bake0102 landed as c625f2ff3c with the refreshed Fornost stamp (156ca3e58f); tests.test_fornost_small ran green on it, 12 tests, 2027-01-02 17:00", "topic": {}, "recorded_by": "152358c2-323a-54a0-9d6f-df15eb9a95ad"}
stage: "live"
stage_note: "Missing to close: the rest of the work: none \u00b7 planned: scenario \u00b7 Every test the ticket names passes on main or has its own ticket"
---

# FIX.2371 — Tests landed red with package wide1230
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Green on main, or with an own ticket: test_door_fit test_fornost_small test_place_walls test_side_small warm_kinds_smoke warm_held_smoke hand_edits_hold_smoke props_smoke.
- No check, limit or ratchet is loosened to get there.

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

## Request 2026-12-30

The user, 2026-12-30, on landing wide1230 with failing tests postponed: "Land the bake, we are really late." Failing at the whole gate (3b08d79d9b): test_door_fit test_fornost_small test_place_walls test_side_small warm_kinds_smoke (hand_edits_hold_smoke has a fix, fix/tharbad-sewer-bases-30). Outcome: each green on main or its own ticket.

## Note 2026-12-30

Red on main since ba3f8c9c9b (package wide1230, 2026-12-30), let through with the user's word: test_door_fit (fix a4520bdd2b), test_side_small (fix d901057ea0 on fix/bake2-housekit-reds-1230, changes bake code), test_place_walls (fix/2333-ring-counter-1230 @ e9981fe5ab, narrows a check: ask the user).

## Decisions and evidence

30 Dec, measured on main a4ff71d72f, rented run main-1230-084650-1136930: test_door_fit, test_place_walls, test_fornost_small and warm_kinds_smoke are green. test_place_walls' counting change is on main as e9485857f3. Still red: test_side_small (pieces past their stretch; cure d3a74ae3a3 waits in house-kit/next-bake-1230, needs a bake), warm_held_smoke (rock_mass on dwarven_cave-corner not in the warm-up list) and props_smoke (26 of 27 sampled woods; ten null-material errors, compare FIX.1704).

## Decisions and evidence

30 Dec: the two other reds, props_smoke and warm_held_smoke, are now in FIX.2390 with another fixer. Left here: test_side_small only, cure d3a74ae3a3 in house-kit/next-bake-1230, needs the next bake. Bugfixing builds nothing more for this ticket.

## Note 2026-12-30

test_side_small.py, warm_held_smoke, warm_kinds_smoke and hand_edits_hold_smoke are green (run scratch-bf-check-main-1230-1230-230914-2068675 on main dd87acf460, 2026-12-30). props_smoke is red for two other causes: six retired pieces (fix/props-smoke-released-1230) and FIX.2416.

## Note 2026-12-31

Per test, from logs (no run of my own). Green in fix-bake-reds-1231-1231-063741 (aae3611d2b, in bake-1231), last line OK: test_door_fit, test_fornost_small, test_place_walls, test_side_small. warm_kinds_smoke exit 0 on fix/loose-things-1231 c2d438d0c5. Owed, no run on main 2081f0838b or the bake line: warm_held_smoke (last green main dd87acf460), hand_edits_hold_smoke (last green d9b9629141). Red: props_smoke 26 of 27 woods, cure FIX.2360. Table: storage/topics/bugfixing-1230/d8-findings.md.

## Note 2027-01-01

1 Jan, on 7905a77fa8: of the tests named here only test_fornost_small (MAPEDIT.1829) and test_house_drawers_ratchet (FIX.2414) are red; props_smoke, warm_held, warm_kinds, hand_edits_hold pass. Table: storage/topics/bugfixing-1230/o1-doors/findings.md.

## Note 2027-01-01

1 Jan 2027, closing review on main b23d4ebf76 (independent, read only): not yet. test_side_small, test_place_walls and test_door_fit pass; warm_kinds_smoke passes. Owed: warm_held_smoke, props_smoke and hand_edits_hold_smoke green on the landed main; they run with the next joined gate. test_fornost_small's road is MAPEDIT.1829's. Two checks look at less than before, both for a reason: a battlement's own stakes do not count as a ring, and a gate tower's parts are no doorway.

## Note 2027-01-01

2027-01-01 on main 0821cb0411: all 4 Python tests passed (test_door_fit, test_fornost_small, test_place_walls, test_side_small — 248/248 OK with FIX.2357's suite).

## Independent review 2027-01-02 · 3ea7e1d927 · indemma-reviewer-large (review round 0102, fresh read-only agent)

- reviewer: indemma-reviewer-large (review round 0102, fresh read-only agent)
- model: opus
- day: 2027-01-02
- sha: 3ea7e1d927
- verdict: hold
- check: test_door_fit.py, test_side_small.py, test_place_walls.py, test_fornost_small.py, props_smoke, warm_held_smoke, warm_kinds_smoke, hand_edits_hold_smoke
- remaining: test_fornost_small is red on main since 5e33110f7b (a8f8913c9e added a cloth row to data/house_kit/materials.json, the Fornost model stamp hashes that file); green again or an own ticket lifts the hold
- source: <storage>/topics/reviews-0102/review-live-six.md
- holders: indemma-reviewer-large (review round 0102, fresh read-only agent)
- recorded_by: 152358c2-323a-54a0-9d6f-df15eb9a95ad

## Independent review 2027-01-02 · c625f2ff3c · indemma-reviewer-large (review round 0102, fresh read-only agent)

- reviewer: indemma-reviewer-large (review round 0102, fresh read-only agent)
- model: opus
- day: 2027-01-02
- sha: c625f2ff3c
- verdict: land
- check: test_door_fit.py, test_side_small.py, test_place_walls.py, test_fornost_small.py, props_smoke, warm_held_smoke, warm_kinds_smoke, hand_edits_hold_smoke
- remaining: none
- source: <storage>/topics/reviews-0102/review-live-six.md
- held_by: indemma-reviewer-large (review round 0102, fresh read-only agent)
- answers: bake0102 landed as c625f2ff3c with the refreshed Fornost stamp (156ca3e58f); tests.test_fornost_small ran green on it, 12 tests, 2027-01-02 17:00
- recorded_by: 152358c2-323a-54a0-9d6f-df15eb9a95ad

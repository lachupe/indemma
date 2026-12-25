---
id: "FIX.1295"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"measurement": "hand_receipts.json after the package bake holds one receipt for every line of the seven house fields; no hand house model unlaid without moved"}
topic_plan: "self"
fast_check: "unit test of the house receipts and the move"
deep_check: "FIX.1294 after-bake check on the package bake"
stage: "in-progress"
branch: "fix/1295-house-receipts-1224"
worktree: "mume3d-refix-f"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-f", "branch": "fix/1295-house-receipts-1224", "started": "2026-12-24T18:24:28Z"}
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "c1e27b0362", "verdict": "land", "check": ["test_hand_field_answers.py"], "source": "storage/verify-queue/review-repaired-1225.md", "held_by": ["indemma-reviewer-1225"], "answers": "test reads the wrapped RECEIPT_FIELDS with re.S; list equals receipt_fields()", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
---

# FIX.1295 — House models moved and receipted: an unseated or plateless hand house model moves and notes moved, house_model and the house fields answer (FIX.832 child 2, slice b, ADR 0216)
## Goal and scope

Request: FIX.832 (P0, Fable H2 2026-12-03): "every hand row (file, id or room key, field) ends each bake with exactly one receipt: taken | moved (why) | waiting (the frame it names) | dropped (the user's words); never absent, never ignored". Split from FIX.832 on 2026-12-20 (its 2026-12-17 state note: "a worker should take one field family per branch").
Outcome: slice b of FIX.832. A stage that cannot seat a hand house model (no plate on the land, unseated) moves it to the room's doorway or middle and notes `moved` (ADR 0216 widened: never drop hand-crafted models unless hand-dropped). house_model, house_inside, house_in_place, built_floor, building, elven_roof, complex answer in the book; the `no plate on the land` branch that leaves a model unlaid without `moved` is deleted. Their rows in the FIX.1294 table move from `open` to `receipt` and the ratchet falls.
Depends on: FIX.1294. Owner track: House Kit (board 01a290a3).
Constraints: ADR 0216 (a hand-chosen model is never dropped by a rule); Fable's plan in FIX.832 (one writer: bake/inputs/hand_receipts.py note(); every reader of a hand row calls note() where it uses the row; never `ignored`).

Fact and owner: hand.receipt, owner bake/inputs/hand_receipts.py:note (docs/contracts/facts.json).

## Acceptance

- Every hand line of those fields has one receipt after the bake (FIX.1294's after-bake check); none unlaid without `moved`.

## Validation

FIX.1294's checks once the fields are `receipt`; the house stage's unit test for the move.

## Decisions and evidence

Parent: FIX.832. Split 2026-12-20 by the FIX.832 session.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-24

Pushed fix/1295-house-receipts-1224 @ 628e4a414f, stacked on unlanded FIX.1296. Changed: the seven house fields answer in the receipt book at release step 8w (bake/edges/house_receipts.py); a model the house stage cannot seat stays in its room and its house_pads row carries moved (bake/surface/house_pads.py). Unrun: every test (incl. new tests/test_house_receipts.py), Godot, bake, gate, screenshots (arch closed for runs). Steps woken (read from the recipe, bake.needs not run): surface step and 8w. Outputs equal: ways.json.gz. Outputs that change: surface.json house_pads rows gain moved (also for kit models), hand_receipts.json gains house lines. To check after a bake: built_floor verdicts read the surface plate (sentry box 7600984, Great Gates 15422782) and may come out moved or waiting; complex is always moved (no room line today). Not closed, no PLEASE LAND sent.

## Independent review 2026-12-25 · c83237c526 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: c83237c526
- verdict: land
- check: test_house_receipts.py
- remaining: built_floor receipt reads plate kind, not the hand's effect: false 'moved' for a built floor on a blob plate (no current line)
- source: storage/verify-queue/review-repaired-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Independent review 2026-12-25 · c83237c526 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: c83237c526
- verdict: hold
- check: test_hand_field_answers.py
- source: storage/verify-queue/review-repaired-1225.md
- holders: indemma-reviewer-1225
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Independent review 2026-12-25 · c1e27b0362 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: c1e27b0362
- verdict: land
- check: test_hand_field_answers.py
- source: storage/verify-queue/review-repaired-1225.md
- held_by: indemma-reviewer-1225
- answers: test reads the wrapped RECEIPT_FIELDS with re.S; list equals receipt_fields()
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

---
id: "FIX.1300"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"measurement": "hand_receipts.json after the package bake holds one receipt for every line of the prop and place fields"}
worker_size: "medium"
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_prop_receipts tests.test_look_receipts tests.test_way_receipts tests.test_hand_field_answers"
deep_check: "tests/test_hand_receipts_baked.py after the package bake"
stage: "in-progress"
branch: "fix/1300-prop-receipts-1224"
worktree: "mume3d-refix-f"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-f", "branch": "fix/1300-prop-receipts-1224", "started": "2026-12-24T18:16:35Z"}
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "6ac69a46e7", "verdict": "land", "check": ["test_prop_receipts.py", "test_look_receipts.py", "test_way_receipts.py"], "source": "storage/topics/bugfixing-1224b/review-independent-1300.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.1300 — Prop and place fields answer in the receipt book: props, add, baked_props, remove, accents, place, landmark (FIX.832 child 7)
## Goal and scope

Request: FIX.832 (P0, Fable H2 2026-12-03): "every hand row (file, id or room key, field) ends each bake with exactly one receipt: taken | moved (why) | waiting (the frame it names) | dropped (the user's words); never absent, never ignored". Split from FIX.832 on 2026-12-20 (its 2026-12-17 state note: "a worker should take one field family per branch").
Outcome: props, add, baked_props, remove, accents, place and landmark answer in the receipt book where they are applied (MapProps and the prop bake), or move to `held`; FIX.1294 rows updated.
Depends on: FIX.1294.
Constraints: ADR 0216 (a hand-chosen model is never dropped by a rule); Fable's plan in FIX.832 (one writer: bake/inputs/hand_receipts.py note(); every reader of a hand row calls note() where it uses the row; never `ignored`).

Fact and owner: hand.receipt, owner bake/inputs/hand_receipts.py:note (docs/contracts/facts.json).

## Acceptance

- Every hand line of those fields has one receipt or a named held check.

## Validation

FIX.1294's checks.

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

Branch fix/1300-prop-receipts-1224 @ 6ac69a46e7 (stacked on the unlanded fix/1296-look-receipts-1224), pushed. Change: bake/props/prop_receipts.py answers props, add, baked_props, remove, place, accents, landmark at step 8w; level exit and spot places, accents and landmark are 'waiting' with the reader named; no bake step or game reader takes a landmark line. bake/folders.json also gains the missing step 'ways' import of look_receipts (FIX.1296). Unrun: all of it (no tests, gate, Godot, bake or screenshots, by the session's limits). Needs: the fast tests of the route, then the package bake and tests/test_hand_receipts_baked.py. NEEDS BAKE.

## Independent review 2026-12-25 · 6ac69a46e7 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 6ac69a46e7
- verdict: land
- check: test_prop_receipts.py, test_look_receipts.py, test_way_receipts.py
- source: storage/topics/bugfixing-1224b/review-independent-1300.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

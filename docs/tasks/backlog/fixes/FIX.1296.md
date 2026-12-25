---
id: "FIX.1296"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "hand_receipts.json after the package bake holds one receipt for every line of the six look fields"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_look_receipts tests.test_way_receipts tests.test_hand_field_answers"
deep_check: "tests/test_hand_receipts_baked.py after the package bake"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
landed: "b03403ea10e0 2026-12-25"
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "b7d308cfa1", "verdict": "land", "check": ["test_look_receipts.py"], "remaining": "receipts seen in the baked world (hand_edits_hold_smoke after bake); merging fix/1300 leaves the imports key bake.edges.look_receipts twice in bake/folders.json", "source": "storage/verify-queue/review-repaired-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "b03403ea10e0 2026-12-25"}
stage: "live"
stage_note: "Missing to close: the rest of the work: receipts seen in the baked world (hand_edits_hold_smoke after bake); merging fix/1300 leaves the imports key bake.edges.look_receipts twice in bake/folders.json; a review of what landed (it judged b7d308cfa1, the work is b03403ea10e0) \u00b7 planned: measurement \u00b7 hand_receipts.json after the package bake holds one receipt for every line of the six look fields"
---

# FIX.1296 — Door and wall look fields answer in the receipt book: door_looks, door_sizes, door_leaves, one_sided_doors, masonry, materials (FIX.832 child 3)
## Goal and scope

Request: FIX.832 (P0, Fable H2 2026-12-03): "every hand row (file, id or room key, field) ends each bake with exactly one receipt: taken | moved (why) | waiting (the frame it names) | dropped (the user's words); never absent, never ignored". Split from FIX.832 on 2026-12-20 (its 2026-12-17 state note: "a worker should take one field family per branch").
Outcome: door_looks, door_sizes, door_leaves, one_sided_doors, masonry and materials hand lines answer in the receipt book from the stage that applies them (bake/edges kit_face, bake_edges); their FIX.1294 rows move to `receipt`.
Depends on: FIX.1294. Owner track: House Kit (board 01a290a3).
Constraints: ADR 0216 (a hand-chosen model is never dropped by a rule); Fable's plan in FIX.832 (one writer: bake/inputs/hand_receipts.py note(); every reader of a hand row calls note() where it uses the row; never `ignored`).

Fact and owner: hand.receipt, owner bake/inputs/hand_receipts.py:note (docs/contracts/facts.json).

## Acceptance

- Every hand line of those fields has one receipt after the bake.

## Validation

FIX.1294's after-bake check.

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

## Code on branch 2026-12-24, unrun

fix/1296-look-receipts-1224 @ b03403ea10 (not gated, not handed over, NEEDS BAKE). Cause: no reader of the six fields called note(); their rows stood open in ROOM_FIELD_ANSWERS, so no receipt and no check. Change: new bake/edges/look_receipts.py, run at release step 8w (way_export.py) in the same book as the way lines; recipe 8w reads add door and edge; six rows now receipt; ratchet 59 -> 53. bake-rules part 8: step that runs once: 8w (seconds). Must stay equal: ways.json.gz/var. Changes with reason: hand_receipts.json gains the six fields' lines. Unrun: every test (new tests/test_look_receipts.py, test_way_receipts, test_hand_field_answers, test_bake_recipe, test_step_folders, way records contract), hold smoke, gate, bake, test_hand_receipts_baked. Expectation from a plain read of the committed old-bake data: a door line of mume:8998838 south has no door there (moved); some hewn masonry lines and dwarven-complex wall materials will read moved.

## Independent review 2026-12-25 · b7d308cfa1 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: b7d308cfa1
- verdict: land
- check: test_look_receipts.py
- remaining: receipts seen in the baked world (hand_edits_hold_smoke after bake); merging fix/1300 leaves the imports key bake.edges.look_receipts twice in bake/folders.json
- source: storage/verify-queue/review-repaired-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

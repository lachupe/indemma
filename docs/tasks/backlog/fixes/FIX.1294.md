---
id: "FIX.1294"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_hand_field_answers.py and tests/test_hand_receipts_baked.py pass on the package bake"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_hand_field_answers"
deep_check: "tests/test_hand_receipts_baked.py after the package bake"
landed: "95364cdfc9d7 2026-12-20"
implementers: ["271a8595-c646-4a59-a1d8-00c451cfea9f", "FIX.832: every hand row gets a receipt", "fix-832-hand-receipts"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "95364cdfc9", "verdict": "land", "check": ["test_hand_field_answers.py", "test_hand_receipts_baked.py"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "95364cdfc9d7 2026-12-20", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1294 — Every hand room field names its answer: receipt, held check, words or the open ticket (FIX.832 child 1)
## Goal and scope

Request: FIX.832 (P0, Fable H2 2026-12-03): "every hand row (file, id or room key, field) ends each bake with exactly one receipt: taken | moved (why) | waiting (the frame it names) | dropped (the user's words); never absent, never ignored". Split from FIX.832 on 2026-12-20 (its 2026-12-17 state note: "a worker should take one field family per branch").
Outcome: a table in bake/inputs/hand_receipts.py names, for every room field the overlay schema allows (bake/layout_py/overlay_check.py FIELDS), how a hand line of it is answered: `receipt` (the stage that notes it), `held` (the check that measures it), `words` (applies nothing: note, server_id, fingerprints) or `open` (the child ticket that will answer it). A new schema field with no answer fails a preflight test; the `open` fields only fall (a ratchet); the after-bake check reads the table, so a field moved to `receipt` is checked for every one of its lines without a new test. Excludes: making any open field answer (children 2 to 7).
Depends on: none
Constraints: ADR 0216 (a hand-chosen model is never dropped by a rule); Fable's plan in FIX.832 (one writer: bake/inputs/hand_receipts.py note(); every reader of a hand row calls note() where it uses the row; never `ignored`).

Fact and owner: hand.receipt, owner bake/inputs/hand_receipts.py:note (docs/contracts/facts.json).

## Acceptance

- (1) Preflight, pure Python: the table's fields equal overlay_check.FIELDS; every answer is one of the four kinds and names its stage, check or ticket.
- (2) The `open` count may not rise over tests/hand_field_answers_ratchet.json.
- (3) After the bake: every line of a `receipt` room field in the room-keyed hand layers (layout, readings) has a receipt.

## Validation

tests/test_hand_field_answers.py (preflight); tests/test_hand_receipts_baked.py test_every_receipt_room_field_line_is_answered (after the bake).

## Decisions and evidence

Parent: FIX.832. Split 2026-12-20 by the FIX.832 session.

## Handoff / resume

Updated: 2026-12-20 (Europe)
Commit: claude/fix-832-hand-receipts-6ebbb9 @ 95364cdfc9d7fea00f3c2b838b4e4ea8bda502bc
Implemented: bake/inputs/hand_receipts.py ROOM_FIELD_ANSWERS (77 room fields: 1 receipt, 7 held by tests/hand_edits_hold_smoke.gd, 3 words, 66 open naming FIX.1295-1300), room_layers(), room_field_rows(), receipt_fields(); tests/test_hand_field_answers.py; tests/hand_field_answers_ratchet.json (open_fields_max 66); tests/test_hand_receipts_baked.py reads the table (replaces the elevation-only test; same 601 lines on today's layers, checked against story.read_elevation_entries()); facts.json hand.receipt guards.
Validation: quick_gate PASSED (1896 s, mostly waiting for a token); handover_check ok; test_hand_field_answers and test_hand_receipts pass. test_hand_receipts_baked runs at landing (no baked receipts on the laptop).
Next action: the coordinator lands it with the package bake.
Blockers / unverified: the after-bake test on the package's output (runs at landing).

## Independent review 2026-12-22 · 95364cdfc9 · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: 95364cdfc9
- verdict: land
- check: test_hand_field_answers.py, test_hand_receipts_baked.py
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

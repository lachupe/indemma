---
id: "FIX.1298"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
verification: {"measurement": "hand_receipts.json after the package bake holds one receipt for every line of the sky, light, look and ceiling fields"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_room_look_receipts tests.test_look_receipts tests.test_hand_field_answers"
deep_check: "tests/test_hand_receipts_baked.py after the package bake"
worker_size: "medium"
stage: "in-progress"
branch: "fix/1298-look-field-receipts-1224"
worktree: "mume3d-refix-e"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-e", "branch": "fix/1298-look-field-receipts-1224", "started": "2026-12-24T18:18:30Z"}
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "3baefa8444", "verdict": "land", "check": ["test_room_look_receipts.py"], "source": "storage/verify-queue/review-repaired-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
---

# FIX.1298 — Sky, light, look and ceiling fields answer in the receipt book (FIX.832 child 5)
## Goal and scope

Request: FIX.832 (P0, Fable H2 2026-12-03): "every hand row (file, id or room key, field) ends each bake with exactly one receipt: taken | moved (why) | waiting (the frame it names) | dropped (the user's words); never absent, never ignored". Split from FIX.832 on 2026-12-20 (its 2026-12-17 state note: "a worker should take one field family per branch").
Outcome: sky, look_sky, lamp, environment, culture, region, biome, ground_color, palette, saturation, mist, particles, ground_cover, looks_out, gloom, eyes, cobwebs, curated, ceiling_rise, ceiling_hall, ceiling_unseen and dome answer in the receipt book where they are applied, or move to `held` with the check that measures them; FIX.1294 rows updated. May split further by stage.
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

fix/1298-look-field-receipts-1224@fd4964819b (on the unlanded fix/1296-look-receipts-1224). Cause: no reader of the 22 fields noted a receipt. Change: all 22 are 'receipt' rows answered at step 8w by bake/edges/look_receipts.py from the room facts (sky, look_sky, indoor, look); ratchet 53 to 31; hold smoke list and its reader test updated; new tests/test_room_look_receipts.py. FIX.1294 rows: ROOM_FIELD_ANSWERS. Unrun: every test (the three fast_check modules, test_hand_receipts_baked, hand_edits_hold_smoke), bake, Godot, gate, gdlint, handover_check, review. NEEDS BAKE (step 8w): hand_receipts.json gains these lines, ways.json.gz must stay equal. Sibling FIX.1300 edits the same RECEIPT_FIELDS const and table: merge by hand.

## Independent review 2026-12-25 · 3baefa8444 · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 3baefa8444
- verdict: land
- check: test_room_look_receipts.py
- source: storage/verify-queue/review-repaired-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

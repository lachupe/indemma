---
id: "FIX.1294"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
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

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

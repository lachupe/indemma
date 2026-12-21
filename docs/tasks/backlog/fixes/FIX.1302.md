---
id: "FIX.1302"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1302 — The other hand layers' rows and the space lines answer: gems, landmarks, rivers, land summits, instances, space fields (FIX.832 child 9)
## Goal and scope

Request: FIX.832 (P0, Fable H2 2026-12-03): "every hand row (file, id or room key, field) ends each bake with exactly one receipt: taken | moved (why) | waiting (the frame it names) | dropped (the user's words); never absent, never ignored". Split from FIX.832 on 2026-12-20 (its 2026-12-17 state note: "a worker should take one field family per branch").
Outcome: the rows of gems_hand, landmarks_hand, rivers_hand, land_hand summits, instances_hand and the space lines' fields (overlay_check SPACE_FIELDS) answer: a table like FIX.1294's for these layers and receipts from their readers. May split by layer.
Depends on: FIX.1294.
Constraints: ADR 0216 (a hand-chosen model is never dropped by a rule); Fable's plan in FIX.832 (one writer: bake/inputs/hand_receipts.py note(); every reader of a hand row calls note() where it uses the row; never `ignored`).

Fact and owner: hand.receipt, owner bake/inputs/hand_receipts.py:note (docs/contracts/facts.json).

## Acceptance

- Every row of those layers has one receipt or a named held check after the bake.

## Validation

A table test like FIX.1294's; the after-bake check.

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

## Map-edit package 2026-12-21

One more field that is accepted and never read: a space's side way (not its front) takes `size` and `look: door` without a word. Read: `said_ways()` in `bake/layout_py/space_schema.py` maps only `sized`. 1845 north draws no door for this reason (found with MAPEDIT.1449). Wanted: read them, or refuse them and name the field to use. List the rows that hold such a field today.

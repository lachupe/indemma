---
id: "FIX.1297"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
worker_size: "medium"
---

# FIX.1297 — Way fields answer in the receipt book: way_models, ways, climb, path_course, trodden, road_style, streets, up_a_tree (FIX.832 child 4)
## Goal and scope

Request: FIX.832 (P0, Fable H2 2026-12-03): "every hand row (file, id or room key, field) ends each bake with exactly one receipt: taken | moved (why) | waiting (the frame it names) | dropped (the user's words); never absent, never ignored". Split from FIX.832 on 2026-12-20 (its 2026-12-17 state note: "a worker should take one field family per branch").
Outcome: way_models, ways, climb, path_course, trodden, road_style, streets and up_a_tree hand lines answer in the receipt book from the way stage (bake/ways placed_ways, 8w) and its Godot side (tools/found_gd/ways/way_rules.gd through its record's hand section); their FIX.1294 rows move to `receipt`. The book must reach stage 8w (today written at 7 and 7s).
Depends on: FIX.1294.
Constraints: ADR 0216 (a hand-chosen model is never dropped by a rule); Fable's plan in FIX.832 (one writer: bake/inputs/hand_receipts.py note(); every reader of a hand row calls note() where it uses the row; never `ignored`).

Fact and owner: hand.receipt, owner bake/inputs/hand_receipts.py:note (docs/contracts/facts.json).

## Acceptance

- Every hand line of those fields has one receipt after the bake.

## Validation

FIX.1294's after-bake check; a unit test of the way stage's notes.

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

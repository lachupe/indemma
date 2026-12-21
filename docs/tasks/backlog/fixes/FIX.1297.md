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
Scope since 2026-12-21 (Big Stabilization's adviser): seven fields here; `climb` (7 lines) belongs to FIX.1301, because its raised pairs are solved in bake/layout_py/space_elevation.py and the final ones exist only from step 8. The way stage is Python only, so no Godot record carries a `hand` section. 7s keeps writing its hand_receipts.json; 8w reads it, adds the way lines (bake/ways/way_receipts.py) and writes the file the release places; step 8 does not read it.
Excluded: `climb` (FIX.1301), regions.json `streets` (FIX.1302), the two `paved` lines that draw nothing (FIX.1326).
Depends on: FIX.1294.
Constraints: ADR 0216 (a hand-chosen model is never dropped by a rule); Fable's plan in FIX.832 (one writer: bake/inputs/hand_receipts.py note(); every reader of a hand row calls note() where it uses the row; never `ignored`).

Fact and owner: hand.receipt, owner bake/inputs/hand_receipts.py:note (docs/contracts/facts.json).

## Acceptance

- After the bake every hand line of way_models, ways, path_course, trodden, road_style, streets and up_a_tree has exactly one receipt (seven of the eight fields in the title; `climb` is met in FIX.1301).
- A `ways` line whose ground way was not chosen by the hand is `moved`, and its why holds the record's own chosen_by, whatever that word is.
- A line that applies to nothing is `waiting` with its reason ("no side of the room is a road").
- A `way_models` line is `taken` when its way stands and carries it; whether the game draws the model is the hold smoke's check.
- The release places one hand_receipts.json, 8w's; step 8 does not read it.

## Validation

Before the bake: tests/test_way_receipts.py, tests/test_bake_recipe.py, tests/test_hand_field_answers.py, tests/test_way_records_contract.py.
After the bake: tests/test_hand_receipts_baked.py; tests/hand_edits_hold_smoke.gd for the drawn models.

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

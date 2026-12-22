---
id: "FIX.1230"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_asset_list.py and stairs_smoke read one way-picker fixture"}
topic_plan: "self"
fast_check: "test_asset_list.py"
deep_check: "stairs_smoke"
landed: "a8c16f84f8fa 2026-12-20"
implementers: ["60a59fa4-9e14-4e7b-9232-08bcdf18b42f"]
review: {"reviewer": "fresh reviewer 4e7bce15 (Antigravity subagent)", "day": "2026-12-19", "sha": "09e3a9bf71", "verdict": "land", "check": ["test_asset_list.py", "stairs_smoke"], "source": "reviewer's own transcript, Antigravity session 4e7bce15 (verdict PASS (LAND) at 09e3a9bf71, FIX.1230's two criteria checked)", "landed": "a8c16f84f8fa 2026-12-20", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1230 — The asset list's picker rule has no parity test with the game's way and entrance pickers
## Goal and scope

Request: the independent review of FIX.964 (2026-12-17, <storage>/ticket-analysis-1216/review-964.md), filed by the Stabilize session.
Outcome: tools/asset_list.py picked_by() repeats two of the game's pickers to tell which installed pieces a drawer can
choose by their row: the way pieces (src/shared/rooms/nature_kit.gd way_pieces(), src/runtime/rooms/room_ways_builder.gd
model_pieces() and pick_model()) and the building pool (entrance.looks). Nothing ties the copy to the game, so a new or
looser picker in the game would make drawable pieces show as `unused`, the list the per-kit reject step works from.
Make the way half share one fixture with the game, as building.pool_pick does (tests/fixtures/pool_pick.json), read by
tests/test_asset_list.py and tests/stairs_smoke.gd; make the entrance half call bake/room_rules/model_pool.py pieces_of
instead of repeating its `look in looks` check.
Depends on: FIX.964 (fix/964-catalogue-only-unused-1217).
Constraints: ADR 0152 (the asset list is a report); one rule, one owner (AGENTS.md principle 1).

Fact and owner: none yet for the stair model choice; add `new: way.pick` beside building.pool_pick if the fixture becomes a parity contract.

## Acceptance

- One fixture lists made-up way rows and the pieces the game's picker returns; both the Python and the GDScript test read it.
- The entrance half of picked_by calls model_pool.pieces_of; no second `look in looks` check remains.

## Validation

Named checks: tests/test_asset_list.py and stairs_smoke read the same fixture; tests/test_model_pool.py (if present) stays green.

## Decisions and evidence

Review of FIX.964 rework @ af79715cab: drift goes one way (a looser game picker makes pieces look unused); picked_by
errs safe today (ignores terrains, tags and the slope fit, so it never marks a drawable piece unused).

## Handoff / resume

Updated: 2026-12-17. Not started.

## Reconciled 2026-12-18 (Stabilize)

Not started: the user's stop on new tickets 2026-12-18 ("finish the tickets you work on and do not start any new"). Status open, no stage, owner unassigned.

## Worked 2026-12-19 (worker fix-1225-1237-1230-models)

Branch claude/fix-1225-1237-1230-models-a21b41 @ a8c16f84f8. The game's way pickers decide through NatureKit.way_serves(),
RoomWaysBuilder.way_allowed() and climb_fits() (called by way_pieces, model_pieces and pick_model). tests/fixtures/way_pick.json
(13 made-up rows and a probe) is read by tests/stairs_smoke.gd way_pick_parity() and tests/test_asset_list.py. picked_by()'s
entrance half calls model_pool.pieces_of(). facts.json row way.pick added (owner pick_model, mirror picked_by).
Validation: quick_gate plain PASSED on arch; stairs_smoke run separately (see hand-over).

## Independent review

Reviewer: Coordinator 7263952b01b1, 2026-12-19. Judged SHA: 09e3a9bf71. It contains the landed commit a8c16f84f8. Verdict: PASSED, for the ownership rule of ADR 0212 only. Original: status board, message b3028610daa0, from Coordinator 7263952b01b1.

## Independent review 2026-12-19 · 09e3a9bf71 · fresh reviewer 4e7bce15 (Antigravity subagent)

- reviewer: fresh reviewer 4e7bce15 (Antigravity subagent)
- day: 2026-12-19
- sha: 09e3a9bf71
- verdict: land
- check: test_asset_list.py, stairs_smoke
- source: reviewer's own transcript, Antigravity session 4e7bce15 (verdict PASS (LAND) at 09e3a9bf71, FIX.1230's two criteria checked)
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

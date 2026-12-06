---
id: "FEAT.348"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "no room to photograph; tests/code on main, nothing to look at: tick Done (shots-no-room-verdicts-1201)"
proven: "2ee3a12a30ec 2026-12-02 gem_stand_smoke,gems_schema_smoke,test_gem_draft.py,test_gems.py,test_socket_fit.py"
---

# FEAT.348 — Sockets step 2a: exit table, turn auto, gem draft tool (no bake change)
## Goal and scope

Step S1a of the socket design: the **exit table** of a gem row, read and checked, with **no change to the baked land**.
- `data/overlays/gems_hand.json` rows gain `exits` [{key "<room> <dir>", side N/E/S/W/top, way, size, leaf, main}]
  (design section 3.1). GemSchema (`src/runtime/world/gem_schema.gd`) and `bake/hand_layers.py` validate it; `resolve()`
  (`bake/socket_bed.py`) checks every key is a real exit and every exit crossing into the socket is in the table.
- `turn: "auto"` accepted in the schema, `hand_layers.py` and `socket_bed.resolve()`; read as 0 until S3.
- `tools/gem_draft.py`: from a gem's rooms and cells, prints a draft row with the exit table filled from the map
  (keys, proposed sides, way kinds from door names).
- Runtime smoke in `tests/gem_stand_smoke.gd`: a space with a drawn gem builds no icon model and no footing.
Owned paths: gem_schema.gd, hand_layers.py, socket_bed.py resolve(), socket_fit.py (table checks), tools/gem_draft.py,
the tests named below, tests/fixtures for gems.

## Acceptance

- The two shipped rows (crown, Dunlending camp) bake to an identical surface: no bake input moves (`bake/stale.py`
  says no bake for this branch, or the rows' outputs are unchanged).
- Bad exit rows (unknown key, way, size, leaf, side; duplicate key; a crossing exit missing) are refused with the reason.

## Validation

Rule tests: test_gems.py `test_exit_rows_refused_for_their_reason`, `test_turn_auto_accepted`; test_socket_fit.py
`test_table_holds_every_crossing_exit_once`, `test_table_key_is_a_real_exit`, `test_side_is_the_arriving_side`;
test_gem_draft.py `test_draft_fills_keys_and_sides`; gems_schema_smoke.gd the same refusals; gem_stand_smoke.gd the
no-icon rule. Then plain `tools/quick_gate.sh`.

## Decisions and evidence

Design: [docs/tasks/sockets/design.md](../../sockets/design.md) (v2 with the user's answers of 2026-11-20, section
"S1 made concrete" by Fable, 2026-11-21). Parent: FEAT.287 (step 1, done).

## Handoff / resume

Updated: 2026-11-21 CET
Commit: see `git log` on feat/sockets-s1 (FEAT.348 commit)
Implemented: `exits` field (GemSchema.exits_fault / hand_layers.exits_fault, same reasons, shared fixture tests/fixtures/gems_rows.json); `turn: "auto"` in both readers and resolve() (turn 0.0, `turn_auto` True, only on auto rows); resolve() carries `exits` with the bake room id and refuses a key whose room is not on the map; rule R8 in socket_fit.pre() (`table()`: key is a real exit, every crossing way once, `side` is the arriving side; documented in `arriving_side()`: outside key west->E, east->W, north->S, south->N, up->bottom, down->top; a key on a gem room uses the leaving side; an AWAY gem has no member to cross into, so only key truth and side are checked); tools/gem_draft.py (reads the map through bake/mapxml); tests/gem_stand_smoke.gd `_front_builds_nothing` asserts GemStand.fronts() (what LocalSpaceRoot asks before standing model, ground, ring). No bake input moved for the shipped rows (they have no `exits`).
Validation: python3 -m unittest tests.test_gems test_socket_bed test_socket_fit test_gem_draft test_tools_conventions test_tools_reach_bake green. GDScript (gem_schema.gd, gems_schema_smoke via fixture, gem_stand_smoke.gd) NOT run (test machine reserved); quick_gate not run.
Next action: run the .gd smokes and plain tools/quick_gate.sh on the test machine, then hand over.
Blockers / unverified: .gd changes untested.

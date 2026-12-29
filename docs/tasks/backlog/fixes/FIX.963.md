---
id: "FIX.963"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "695a127a99df 2026-12-18"
implementers: ["fixer-963"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.963 — Side meshes draw one model each: a side's variant is chosen by a rule (words, culture, state, hand), not a single list
## Goal and scope

Every side mesh the bake lays draws one to three models in the game, picked by a hash of the edge alone (`SideDraw.variant_from`), with no room words, culture, state or hand: `fence` 9,726 pieces are 75% split-rail and 25% wattle everywhere; stone, tuft, scree, log, wall, step, rubble, ice, wall_broken, fence_fallen have exactly one model. ADR 0133 (accepted) says variety is chosen by fit, the room's words, a hash of the room, with a hand choice winning; side meshes do none of it, and a model for a mesh goes into eight lists (`bake/side_pieces.py` MESHES, GROW, LONG_MESHES; `bake/side_census.py` LINEAR; `src/runtime/world/side_draw.gd` stand-in map, MODEL_OF, LINEAR; `tools/side_closers_census.py`), which is why nobody adds variants. Root cause to remove: a variant is a field of the piece decided once in the bake (from the course's kind, the room's culture, desolation state and the hand), the game only draws it, and the mesh families live in one table both sides read.

Fact and owner: new: `side.variant` (which model a side piece draws), today decided in the game by `SideDraw.variant_from()` from a list in `SideDraw.MODEL_OF`; ADR 0133 is the rule it must follow.

## Acceptance

- `tools/variant_census.py` shows no side mesh with 3+ installed candidate models drawing one model for more than 60% of its pieces, except where a rule names the reason.
- A fence of a hobbit farm, an elven garden, a ruined orc yard and a plain road differ by rule; the same room draws the same model after a rebake; a hand line wins.
- One table lists the side mesh families; adding a model touches that table only (a contract test forbids the old lists).

## Validation

python3 tools/variant_census.py (before and after, same world); a contract test that no mesh name is listed outside the one table; quick_gate; the landing's bake and a picture check by the verifier (not a worker bake).

Named checks: a new test: test_side_variant_table.py (to be written by the fix: no side mesh name is listed outside the one table, and no family with 3+ installed models draws one model for more than 60% of its pieces without a named rule).

## Decisions and evidence

Measured 2026-12-06 on the release bake: see `docs/tasks/backlog/fixes/FIX.964.md` for the unused models. Candidates for fence: rustic_fence_* (8 pieces, only the prop kind fence_run draws them), rustic_fence_broken, rustic_fence_picket_gate, dungeon_iron_fence_spiked_*, m1121l_*, next_post_rail_fence_run, EmaceArt EA03_Fence_* (released, no piece). The prop kind `fence_run` already follows ADR 0133 (any lists, culture and state tags); the sides do not. Do not widen MODEL_OF with more duplicates: that is a weighted default again.

## Re-check 2026-12-17 (old bugs batch 22): still real, not started

On origin/main c2edf61d5d, the game still chooses the variant: src/runtime/world/side_draw.gd `variant_from()` hashes the edge or the position over `MODEL_OF`, and fence is still 75% split rail and 25% wattle. side_pieces.bin has no variant column, and the mesh lists are still spread over several files.

Order of work (ADR 0331):
1. One table of the mesh families (a data file) that the bake, side_draw.gd and the censuses read, plus a contract test against the old lists.
2. A variant column in side_pieces.bin, written by the bake and read by the game; the game's hash goes.
3. The fence rule (course kind, culture, desolation state, a hand line wins).

Fewer dead models to choose from after FIX.964 step one: `python3 tools/variant_census.py` lists them by kit.

## Handoff / resume

Updated: 2026-12-17
Commit: fix/variants-1206
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: measurement only (tools/variant_census.py)
Validation: python3 tools/variant_census.py; tests.test_variant_census
Next action: step 1: one mesh family table with a contract test; then the column; then the fence rule
Blockers / unverified: needs a coordinator bake for the column

## Decision 2026-12-11: the carrier is a variant column in the bake (ADR 0331)

The user, 2026-12-11 (trackc-decide-1211), chose: the bake decides each side piece's variant and writes it as a column of `side_pieces.bin`; the game only draws it; one table of mesh families (not new mesh names per family). Fence is the first family. Next action: implement per the Goal and scope; needs a coordinator package's bake. The design blocker is lifted.

## Handoff 2026-12-17 (stabilize): all three steps on fix/963-side-variant-rule-1217

Updated: 2026-12-17
Commit: fix/963-side-variant-rule-1217
Implemented:
1. One family table, `data/props/side_families.json` (`families`: models, linear, rule, closed; `rules.fence`). The bake (`bake/side_pieces/side_variants.py`), `side_draw.gd` (preload), `tools/variant_census.py`, `tools/side_closers_census.py` and `tools/asset_list.py` read it. Deleted: MODEL_OF, CLOSED_MODEL, LINEAR, variant_from, model_facts in side_draw.gd, and the censuses' own lists. `tests/test_side_families.py` and the facts row's forbid keep them out.
2. side_pieces.bin schema 2: the record is 22 bytes and the last byte is the variant. `side_frames.encode` writes it from `side_variants.column`; `side_pieces.gd` and `side_pieces_file.py` read it. The game's hash is gone with no fallback; a schema 1 file raises OldSidePieces.
3. The fence rule in `side_variants.choose`: a hand line's `model` (sides_hand.json) wins, then the worst desolation of the edge's rooms, then the people of either room (place.people), then the course kind (field_fence), else the plain set. crc32 of the edge key picks within the set, so a course draws one model and a rebake draws the same. New facts row `side.variant`.
Validation: tests.test_side_variants, tests.test_side_families, tests.test_variant_census, tests.test_side_closers_census, tests.test_fact_owners, tests.test_side_pieces. Dry run of the rule over the shipped 708704 pieces (people from the store, desolation from the record, kinds from a preflight plan): fence split_rail 25.6%, post-rail run 26.2%, three-post 16.0%, wattle 15.7%, low braced 8.5%, rail heavy 5.9%, broken 2.1%; rock 32/35/33%. Fence reasons: plain 4708, people 2791, kind 1898, desolation 576.
Next action: land in a package with a bake (schema 2). Then take pictures of a hobbit farm fence and a ruined orc yard fence, room view and side view.
Blockers / unverified: the drawn result is unverified until a bake. Five shipped-bin tests (test_side_rows.Shipped, test_side_bare_edges.Ratchet, test_side_small x2, test_open_world_kits.Baked) raise OldSidePieces until then. The thicket draws its closed model on 99% of its pieces; that is the existing rule (2 models, under the 3-candidate line).

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check: the change alters which fence and rock models are drawn on the map, and the note asks for pictures of a hobbit farm fence and a ruined orc yard fence; none were taken

Look at: a hobbit farm fence in the Shire and a ruined orc yard fence, room view and side view

Pictures:

## Refresh 2026-12-22

Landed: 695a127a99 (2026-12-18), with the bakes since; "no bake yet" in the handoff of 2026-12-17 is over. The verdict of 2026-12-19 named no fault, it only lacked a room. Reviewed before landing (the record did not say so): LAND (<storage>/ticket-analysis-1216/review-963.md). Open: the named check (tests/test_side_variants.py).

## Verification 2026-12-26

Already fixed on origin/main (7f443584cd). Named check tests/test_side_variants.py (13 synthetic tests), tests/test_side_families.py (10 contract tests) and tests/test_variant_census.py (4 tests) already exist on main and pass (104/104 OK in 36.4 s). variant_census.py against schema-4 side_pieces.bin (634,379 records) reports 0 LOPSIDED side meshes. Seven verification shots captured on rented (storage/rented/results/fix-963-side-variant-tests-1226-1226-001416-3441436): 2636 hobbit wattle fence, 111338 orc heavy-rail fence (no ruined orc fence exists in side_pieces.bin), 106402 burned-out farm broken/heavy-rail fences. Details: storage/topics/bugfixing-1225-b2/FIX.963-findings.md. No code change needed.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

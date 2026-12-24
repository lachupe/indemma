---
id: "FIX.850"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Tickets Verification"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
stage: "in-progress"
branch: "fix/850-refix-1224"
worktree: "mume3d-refix-e"
assignment: {"session": "98eadd96-ad25-5797-8023-ee0843e66119", "name": "Tickets Verification", "machine": "archalpha", "worktree": "mume3d-refix-e", "branch": "fix/850-refix-1224", "started": "2026-12-24T18:28:04Z"}
worker_size: "large"
---

# FIX.850 — Rule output left in the hand layer: house_in_place flags, wave space lines and joins (FIX.797 H1 follow-up)
## Goal and scope

FIX.797 H1 moved the models a rule chose out of data/overlays/layout_hand.json into the house census. The rest of the rule output tools/house_spaces.py writes into the hand layer stays there: rooms' `house_in_place` flags, the wave space lines (`house_model: true`, `front`, `portals` with "FEAT.271 wave N, by rule" evidence), `house_join`/`add` of join rows. 'The hand wins' then still protects a rule's line. Move them to a layer of their own (the census or found.json's rules) so the hand layer holds the user's lines only.

Fact and owner: hand.model (owner tools/place_by_hand.py:write_layer); a new row for the rule's place lines

## Acceptance

- No hand line's words name a rule (place_by_hand.who_chose() over every line, not only model lines).
- Pictures do not move (the H1 probes: probe_models.gd, space_dump, room_fingerprint --against).

## Validation

test_fact_owners HandModels widened; quick_gate; the H1 proofs.

Named checks: tests/test_fact_owners.py asserts that no hand line's words name a rule (HandModels widened to every line, not only model lines).

## Decisions and evidence

Risk R4 of the H1 plan (<storage>/houses-sides-1202/h1/PLAN.md); out of H1's scope (models only).

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none (filed from fix/chooser-types, FIX.797 H1)
Implemented: nothing yet
Validation: none yet
Next action: decide the layer (census or found) with the Coordinator
Blockers / unverified: none

## State 2026-12-17 (old bugs batch 17): still open, inventory and the question

Still there on main df13338e84: data/overlays/layout_hand.json holds 250 room lines with `house_in_place` (216 of them that flag alone,
the rest with a hand's position, size, local or materials beside it) and 110 space lines whose evidence reads "FEAT.271 wave N, by rule
(tools/house_waves.py)", several also carrying a person's lines (e.g. space:a-prison-cell's FIX.793 S2a walls note), so a move is field by
field, not line by line. Not attempted in this batch: it is a data move of ~360 lines plus the writer (tools/house_spaces.py), the
widened who_chose() guard over every line, the H1 picture proofs (map Godots) and a bake, which is more than one worker's problem here.

Question for the Coordinator (Fable's call while the user is away), recommended first:
1. The census layer (data/overlays/house_census.json, under the hand, over readings): it already holds the rule's models with the hand
   layer's field names, so the merged overlay is unchanged by construction. ADR 0232 needs an amendment: tools/house_spaces.py becomes a
   second writer (or its waves write through house_waves.write_census()), and "the census only shrinks" no longer holds for flags and joins.
2. found.json's rules: one designated writer already, but it sits under the readings, so a moved line could lose to a reading and move
   pictures; it needs its own proof per line.

## User decision 2026-12-17

Asked where the rule output in layout_hand.json (250 rooms' house_in_place flags, 110 rule-made space lines, some mixed with a
person's edits) should move: the census layer (house_census.json, field by field; merged result unchanged; amends ADR 0232 with a
second census writer), the found layer's rules (pictures may move), or leave it. The user chose "Census layer (Recommended)".

## Slice 1 (2026-12-17): the rooms' house_in_place flags in the census

Branch fix/850-rule-output-census-1217. ADR 0416 (amends ADR 0232, quoting the user's choice).
Implemented: tools/house_spaces.py place_in_place() writes a building's `house_in_place` into the census (through house_waves.write_census());
write_in_place() no longer writes or pops flags in the hand layer. house_waves.census_move() moves every room's flag field by field
(`--census-move` ran once: 250 room lines; a person's position, size, local, note stay on the hand line). place_by_hand.write_layer() refuses
rule_fields() (RULE_FIELDS: rooms' `house_in_place`). Facts: new row building.census_in_place; building.census_model, hand.model amended.
Proof: the merged stack (every shipped layer but found.json, bake/room_rules/room_facts/overlay.layer) is identical before and after for all
30,008 rooms and 923 spaces (and terrain, regions, areas): pictures cannot move. Rule test on made-up data: test_house_model_owner
CensusMove.test_the_merged_lines_are_the_same_after_the_move. Guard on the real layer: test_fact_owners HandModels.test_no_hand_line_holds_a_rules_field.
Next (slice 2): the 110 wave space lines and the join rows' `house_join`/`add`. First make every reader of the hand layer's `spaces` alone read
the census under it (bake/land/house_solve.py lines(), bake/inputs/space_records.py, bake/side_pieces/side_houses.py, bake/cave_shell/rooms.py,
bake/planes/building_fronts.py, bake/planes/entrance_fronts.py, bake/layout_py/found_review.py, tools/place_culture.py, tools/space_ids.py,
tools/space_numbers.py, tools/world_caves_spec.py, tools/entrance_census.py, tools/readings_instances.py, found_tool.gd's spaces_path), then
move field by field (house_spaces.wave_line()/write_apart()/join rows write the census; the houses.json spec stops carrying wave lines into
place_by_hand apply), and add those fields to RULE_FIELDS. Mind lists (`add`, `house_join`) replace, not join, in the merge.

## State 2026-12-24: slice 2 not made, read only (no runs allowed)

No code or data changed; fix/850-refix-1224 is at origin/main 95d38da78b, nothing to push. Nothing run: no test, Godot, gate or bake. Counted today: 111 hand space lines whose evidence says 'by rule' (2 also name a MAPEDIT or FIX id, so sort those field by field), 2 lines with house_join, 102 census space lines (all have a hand line; fields model and evidence only). Why it was not made: the census reaches the bake today only through the Godot steps' settle (bake/bake_inputs.py, house_census.json 'read'). The Python bake steps declare layout_hand.json and not the census (bake/recipe.py PLACEMENT; bake/shared/hand_layer_files.py has no census row). Moving wave lines therefore needs a new declared input and per-entry wake keys as well as the reader changes (docs/contracts/bake-rules.md), and that needs runs to prove. A half move would change the layout silently. Readers, narrowed by the fields they take: need the census under the hand: bake/land/house_solve.py lines() (house_model, house_join, house_apart, house_under), bake/inputs/space_records.py, bake/cave_shell/rooms.py (about line 561), bake/layout_py/found_review.py (check), tools/place_culture.py, world_caves_spec.py, entrance_census.py, readings_instances.py, space_numbers.py and space_ids.py (census keys and numbers too), found_tool.gd. Read only fields no wave line carries, so no change needed: building_fronts.py hand_caps() (model_scale, model_height), entrance_fronts.py outside_none() (outside, display hidden), side_houses.py (members). Next, when runs are allowed: one reader function for hand-over-census (replacing house_waves.merged_spaces), census declared as a bake input, then the writers (house_spaces.py wave_line, write_apart, join rows, houses.json) and RULE_FIELDS; prove merged lines identical and bake fingerprints unchanged. Size large. No user question: the census layer is already chosen (ADR 0487).

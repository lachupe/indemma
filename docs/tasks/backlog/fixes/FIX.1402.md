---
id: "FIX.1402"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bake"
verification: {"scenario": "A value one of the four steps reads in a hand layer changes: the step wakes; another part of the layer changes: it stays asleep. A step that opens a layer or the map undeclared stops with the file's name"}
topic_plan: "self"
fast_check: "test_step_folders: a made-up step that opens a layer undeclared stops with its name, one that declares it wakes when the part it reads changes and only then"
deep_check: "The next bake: the done.json of 7k, 7c, 7s and 8f name the layers they open, and no step of the recipe is stopped"
stage: "handed-over"
branch: "fix/1402-unwatched-layers-1222@5bb3dc15cb"
worktree: "mume3d-bakeholes"
stage_note: "gate passed on this SHA; reviewed; for the 13:00 bake with the other bake fixes"
assignment: {"session": "2745cdd2-aab8-5221-8987-7075e448bfa1", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bakeholes", "branch": "fix/1402-unwatched-layers-1222@5bb3dc15cb", "started": "2026-12-22T01:54:04Z"}
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
review: {"reviewer": "a fresh review agent (REVIEW-1402, REVIEW-1401)", "day": "2026-12-22", "sha": "5bb3dc15cb", "verdict": "land", "check": ["test_layer_parts.py", "test_step_folders.py"], "source": "<storage>/bake-review-1221/checks/review/REVIEW-1402.md: land with one change, made in 5bb3dc15cb and confirmed in REVIEW-1401.md", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1"}
---

# FIX.1402 — A changed cave ceiling, road material or town edge can stay out of the world: steps 7k, 7c, 7s and 8f open hand layers nothing watches
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Code spaghetti and rewrites, bugs - what do we have to fix?"
Outcome: a hand layer a step opens wakes that step. Since ADR 0356 `step_folders.check()` leaves the map and the 22 layers of
`overlay_defaults.DEFAULTS` out of a step's recorded reads (`manifest.per_room_data()`), because they should reach it as `entry` pieces. Four steps
of the world's making, and the verify step 10, declare no `entry` pieces and open layers as files:

| Step | Opens, watched by nothing | Where |
|---|---|---|
| 7k caves | `readings_ceilings.json`, `places_envelopes.json`, `layout_hand.json` (the spaces' `below`) | `bake/cave_shell/rooms.py run_sources()`, `open_shafts()` |
| 7c cover | `readings_materials.json`, `found.json` | `bake/surface/road_surfaces.py load_materials()`, the recorded streets |
| 7s sides | `regions.json`, `readings.json`, `readings_sides.json`, `readings_materials.json`, `found.json` | `bake/side_pieces/side_city.py town_edges()`, `bake/side_plan/side_hand.py sea_cliffs()`, `bake/surface/desolation.py record()`, `side_miniature` |
| 8f far view | `regions.json`, the map | `bake/land_inputs/land_inputs.py`, by `bake/far/far_levels.py` |
| 10 verify | `found.json`, the map | `bake/tools/verify.py` (it runs after every changed bake anyway) |

What goes wrong: a ceiling reading of a cave room changes, steps 5 and 7 run and give the same bytes, 7k answers "unchanged", the cave keeps its old
ceiling and the release is stamped fresh. `undeclared_data_reads()` hides it: with any `sources` a file among the 75 inputs counts as declared.
Two more forms of the same hole: a layer that comes with a kept result (the desolation record in 7s) stands in no recorded read at all, and
`sources=True` of a transformer step is summed by nothing, so it declares nothing.
Exclusions: narrowing the inputs of steps 5 and 7. **This ticket comes first**: their one sum over all inputs is what wakes the others today.

Depends on: none. Related: FIX.1180 (forked tiles lose their code record), BAKE.117, BAKE.129.
Constraints: ADR 0356 (per-room data comes as pieces), ADR 0328.

Fact and owner: none decided; the freshness rule stays `bake/step_folders.py why_not()`.

## Acceptance

- Each of the four steps (10 too, by the whole of what it opens) wakes when a value it reads in one of these layers changes, and stays asleep when another part of the layer changes.
- A step that opens one of the 22 layers or the map without declaring it (as `entry` pieces, a declared part or a source) stops the bake with
  the file's name. No printed note.
- No other step of the recipe fails that check on a bake with an empty store.

## Validation

Fast: a test over a made-up step that opens a layer (must fail) and one that declares it (must wake). `tests/test_step_folders.py`.
Deeper: in the next bake the four steps' `done.json` name the layers.

## Decisions and evidence

Code read 2026-12-21 (main f8f05de054); `steps/X2-orchestration.md` section 2 has the same list from the kept `done.json` files.
No stale release found: between 14 and 21 December `readings_materials.json` moved in 3 releases, `readings.json` in 4, `regions.json` in 1; the step ran
in every one of those packages for another reason. The two cave layers have not moved since 5 December.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: the tip of `fix/1402-unwatched-layers-1222`
Implemented: `step_folders.watches()` and `opened_layers()` stop a step that opens the map or a layer it declares in no way; the five steps name the
parts they take (`bake_inputs.FIELD_PARTS`, `<file>#<part>` in `Code.sources`); a step's record names the layers a kept result brought.
Validation: tests `test_step_folders` (HandLayers), `test_layer_parts`, `test_code_ran`, `test_step_record_contract`. The rule over four kept bakes: with
the old recipe it names 7k, 7c, 7s, 8f and 10, with the new one no step. The kept records list the opened layers only for steps without `sources`; for
7k, 7c, 7s and the other steps with sources the static reach of the code that ran stands in.
Next action: the Bake session checks the diff and has it reviewed, then lands
Blockers / unverified: no bake has run with it (the deeper check); what a Godot process opens (8g, 8f, 8t) is not recorded, so the rule cannot see it

## Review 2026-12-22 and one repair round

Fresh review of b6856a9038: land with changes (<storage>/bake-review-1221/checks/review/REVIEW-1402.md). No healthy bake is stopped, no field is read today outside its declared part, only 7c, 7s, 7k, 8f, 9 and 10 run again (about 2.6 minutes at best; 8f took 18 to 405 s in kept bakes). Repair in work: a recording test that fails when a reader asks for a field its part does not hold (sea_cliffs, town_edges, load_world and desolation.record had none), and the stop message names the field parts. Known and left: a side_kinds entry with neither kind nor cliff overrides a lower layer in sea_cliffs() and does not count in the part's sum; none of the 3,261 entries is like that. The hand-typed field lists (bake_inputs.FIELD_PARTS) go with PERF.173. Merge with tools/test-review-1221: two places in bake/recipe.py, ours at 7s, theirs at 7y and 10.

## Independent review 2026-12-22 · 5bb3dc15cb · a fresh review agent (REVIEW-1402, REVIEW-1401)

- reviewer: a fresh review agent (REVIEW-1402, REVIEW-1401)
- day: 2026-12-22
- sha: 5bb3dc15cb
- verdict: land
- check: test_layer_parts.py, test_step_folders.py
- source: <storage>/bake-review-1221/checks/review/REVIEW-1402.md: land with one change, made in 5bb3dc15cb and confirmed in REVIEW-1401.md
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1

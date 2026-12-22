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
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
stage: "in-progress"
branch: "fix/1402-unwatched-layers-1222"
worktree: "mume3d-bakeholes"
stage_note: "A subsession of the Bake session does it; the Bake session checks"
assignment: {"session": "2745cdd2-aab8-5221-8987-7075e448bfa1", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bakeholes", "branch": "fix/1402-unwatched-layers-1222", "started": "2026-12-22T00:00:21Z"}
---

# FIX.1402 — A changed cave ceiling, road material or town edge can stay out of the world: steps 7k, 7c, 7s and 8f open hand layers nothing watches
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Code spaghetti and rewrites, bugs - what do we have to fix?"
Outcome: a hand layer a step opens wakes that step. Since ADR 0356 `step_folders.check()` leaves the map and the 22 layers of
`overlay_defaults.DEFAULTS` out of a step's recorded reads (`manifest.per_room_data()`), because they should reach it as `entry` pieces. Four steps
declare no `entry` pieces and open layers as files:

| Step | Opens, watched by nothing | Where |
|---|---|---|
| 7k caves | `readings_ceilings.json`, `places_envelopes.json` | `bake/cave_shell/rooms.py run_sources()` |
| 7c cover | `readings_materials.json` | `bake/surface/road_surfaces.py load_materials()` |
| 7s sides | `regions.json`, `readings.json`, `readings_sides.json` | `bake/side_pieces/side_city.py town_edges()`, `bake/side_plan/side_hand.py sea_cliffs()` |
| 8f far view | `regions.json`, the map | `bake/land_inputs/land_inputs.py`, by `bake/far/far_levels.py` |

What goes wrong: a ceiling reading of a cave room changes, steps 5 and 7 run and give the same bytes, 7k answers "unchanged", the cave keeps its old
ceiling and the release is stamped fresh. `undeclared_data_reads()` hides it: with any `sources` a file among the 75 inputs counts as declared.
Exclusions: narrowing the inputs of steps 5 and 7. **This ticket comes first**: their one sum over all inputs is what wakes the others today.

Depends on: none. Related: FIX.1180 (forked tiles lose their code record), PERF.146, FEAT.604.
Constraints: ADR 0356 (per-room data comes as pieces), ADR 0328.

Fact and owner: none decided; the freshness rule stays `bake/step_folders.py why_not()`.

## Acceptance

- Each of the four steps wakes when a value it reads in one of these layers changes, and stays asleep when another part of the layer changes.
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

Updated: 2026-12-21 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine, then fix; a fresh reviewer checks the record first (ADR 0371)
Blockers / unverified: see the evidence

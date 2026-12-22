---
id: "FEAT.728"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Laptop trees"
verification: {"scenario": "On the light tree kit every tree with own levels is drawn from its own middle level at its placed height, and a piece without levels keeps its stand-in"}
topic_plan: "self"
fast_check: "far_levels_smoke"
deep_check: "tree_kit_switch_smoke"
implementers: ["Laptop trees"]
stage: "in-progress"
branch: "feat/728-laptop-trees-1222"
worktree: "mume3d-laptoptrees"
stage_note: "Trial: light kit starts at the own middle level"
assignment: {"session": "Laptop trees", "name": "Laptop trees", "machine": "archalpha", "worktree": "mume3d-laptoptrees", "branch": "feat/728-laptop-trees-1222", "started": "2026-12-22T10:20:05Z"}
---

# FEAT.728 — Laptop setting: trees start at their own middle level instead of the simple stand-in trees
## Goal and scope

Request: the user, 2026-12-22, to the proposal quoted below: "Yes, try it".
Outcome: on the light tree kit (presets Laptop and Minimum) a tree that has authored levels is drawn from its own middle level near the camera, then its far level, instead of a stand-in tree. Pieces without levels keep their stand-in. A trial.
Depends on: FEAT.321
Constraints: ADR 0469 (every model is read before Play and kept), ADR 0140 (workers do not bake).

Fact and owner: `model.replacement`, `data/props/rules.json:model_set`

## Acceptance

- On the light tree kit every tree with own levels starts at its middle level, ends at its far level, wears the full model's material and stands as tall as the light kit placed it.
- On the light tree kit a piece without own levels keeps its stand-in; the full kit is unchanged.
- No bake: no file or table row that the bake reads changes.
- The user has seen near pictures and the FPS on the laptop before and after, and says whether it stays.

## Validation

Fast: `far_levels_smoke` (the light kit's rule on every piece it swaps), `graphics_settings_smoke`.
Deep: `tree_kit_switch_smoke` (a drawn room, kit switched in place and while away), `barrier_preload_smoke`, `kit_warmer_smoke`, `cover_plan_smoke`.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request and decision 2026-12-22

The user saw a laptop picture of a near tree with huge leaves and asked: "Plausible or a bug?" Measured: on the Laptop and Minimum presets (trees: light) rules.json model_set.light_of swaps every tree for a stand-in of 298 to 976 triangles at every distance; scaled to 12 m, half of the broad stand-in area lies in triangles with edges over 1.6 m (full oak 1.0 m, beech 0.6 m), the willow 2.5 m. Vegetation proposed: "trying them [the new middle versions, about 2,000 triangles] close up on Laptop in place of the simple trees ... I would measure the FPS on the laptop first, once the trees have landed." The user, 2026-12-22: "Yes, try it". Wanted: a tree with authored levels starts at its middle level when the kit is light (as field_replacement() already does for bushes), then its far level; stand-ins stay only for trees without levels. A trial: it becomes the default only after near pictures and an FPS comparison on the laptop, before and after, and the user has seen both. Open: placement and footprints read the light entry sizes (NatureKit.*(piece, light)), so say whether a bake is needed; memory of the full trees sheets on the laptop. Depends on FEAT.321 (feat/321-all-tree-levels-1222).

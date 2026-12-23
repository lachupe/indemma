---
id: "FIX.1544"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Vegetation"
verification: {"scenario": "No rule names the three bushes; every other place keeps its bush"}
topic_plan: "self"
fast_check: "tests/test_asset_names.py"
deep_check: "props_smoke"
implementers: ["Vegetation"]
stage: "handed-over"
branch: "fix/1544-three-bushes-out-1223@e04efc13d1"
worktree: "mume3d-trees-a"
stage_note: "On top of feat/321-plants-next-bake-1223; needs a bake. Gate 5 of 5 and 26 Python modules, 7 more smokes, 64 release tests, census 0 problems"
assignment: {"session": "Vegetation", "name": "Vegetation", "machine": "archalpha", "worktree": "mume3d-trees-a", "branch": "fix/1544-three-bushes-out-1223@e04efc13d1", "started": "2026-12-23T08:30:22Z"}
---

# FIX.1544 — Take the poor blackthorn, hawthorn and wild rose bushes out; hazel, juniper and bilberry stand there
## Goal and scope

Request: the user, 2026-12-23, "Yes, drop them", to the question whether to drop blackthorn, hawthorn and rose and let hazel, juniper and bilberry stand in their places.
Outcome: the game no longer draws the three. Bilberry stands for the wild rose, also as the flowering bush, juniper for the blackthorn, hazel for the hawthorn. Every other bush stays as it is. The thorn hedge barrier and the ground cover's thorn and rose tufts, drawn in code, are not part of it.
Depends on: FIX.1413 and FEAT.321 (feat/321-plants-next-bake-1223, handed over for the next bake).
Constraints: the model files stay in the pool, out of the release. Good models are FEAT.736.

Fact and owner: `model.replacement`, data/props/rules.json:model_set

## Acceptance

- No rule names m1121_wild_rose, m1121_blackthorn, m1121_hawthorn or their light stand-in.
- A place that had another bush before keeps it.

## Validation

Fast: tests/test_asset_names.py, tests/test_plant_levels.py. Deep: `props_smoke`, `meshy_looks_smoke`, `graphics_settings_smoke`.

## Decisions and evidence

- Which finished bush stands for which of the three: decided by Vegetation. The user named the three replacements as a group.

## Handoff / resume

Updated: 2026-12-23
Commit: branch fix/1544-three-bushes-out-1223
Implemented: see the branch
Validation: not run yet
Next action: gate, review, hand over for the next bake
Blockers / unverified: none

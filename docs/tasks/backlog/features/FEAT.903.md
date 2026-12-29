---
id: "FEAT.903"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"
verification: {"scenario": "House open with low solid walls and no glass; one lens of one size on every other solid object"}
topic_plan: "self"
fast_check: "see_through_smoke"
deep_check: "wall_fade_cone_smoke"
implementers: ["House kit", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
stage: "in-progress"
branch: "feat/one-lens-1229"
worktree: "mume3d-hk-sight-1229"
assignment: {"session": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "name": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "machine": "archalpha", "worktree": "mume3d-hk-sight-1229", "branch": "feat/one-lens-1229", "started": "2026-12-29T20:48:38Z"}
---

# FEAT.903 — The house you stand in opens with low cut walls; everything else in the way gets one lens
## Goal and scope

Request: the user's words are in ADR 0602 (Evidence), 2026-12-29.
Outcome: ADR 0602 as drawn. The character's own building: no lid, near walls cut to a low solid edge with a closed top, far walls whole.
Anything else in the way: one lens, the same on every solid object. No milky or dotted layer.
Depends on: FEAT.902 (gate), branch fix/see-through4-1229
Constraints: ADR 0602, 0501 (which rooms are one building), 0092 (a model opens only when it covers the figure)

Fact and owner: the lens has one owner, `src/runtime/ground/sight_cone.gd` with `sight_cone.gdshaderinc`; what is claimed on a piece stays with `PieceSurfaces`

## Acceptance

- In a house: lid gone, near walls stand as a low solid edge, far walls whole, no glass and no dots (Tharbad 11593, one more house).
- In the Tharbad gate 11543: the wall in the way is cut low, as in a house.
- Behind another house, tower or model: one clean opening round the character, the same size on roof, wall and model.
- First person and the see-through setting off: nothing is cut or opened.

## Validation

Smokes: see_through_smoke, wall_fade_cone_smoke, fade_callers_smoke, fade_orders_smoke, gate_tower_smoke, structure_dial_smoke, closer_sight_smoke, sight_thinned_smoke; tests/test_sight_parity.py.
Visual: before and after pictures, then the user's look before landing.

## Decisions and evidence

- The user decided ADR 0602, 2026-12-29.

## Handoff / resume

Next action: build on feat/one-lens-1229

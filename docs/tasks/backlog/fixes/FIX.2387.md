---
id: "FIX.2387"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "927ad807-151c-5fc8-8bcf-b5815dc2ebac"
verification: {"test": "From 117943 and 120219 no wall under the tower's model is drawn; inside the tower its walls stand"}
worker_size: "small"
topic_plan: "self"
fast_check: "wall_holes_smoke"
deep_check: "space_shell_smoke"
stage: "handed-over"
branch: "fix/shell-walls-1230"
worktree: "mume3d-guide-1230"
assignment: {"session": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "name": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "machine": "archalpha", "worktree": "mume3d-guide-1230", "branch": "fix/shell-walls-1230", "started": "2026-12-30T07:17:11Z"}
implementers: ["927ad807-151c-5fc8-8bcf-b5815dc2ebac"]
review: {"reviewer": "indemma-reviewer", "model": "claude-opus-5-6", "day": "2026-12-30", "sha": "fc8953b8a47f", "verdict": "land", "check": ["space_shell_smoke", "wall_holes_smoke"], "source": "indemma-reviewer hand-back message to session 927ad807, 2026-12-30", "topic": {}, "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
---

# FIX.2387 — Room walls drawn again outside a tower that stands as one model (Decaying Tower, Bree gate tower)
## Goal and scope

Request: the 0.6.0 release check (coordinator, 2026-12-30): space_shell_smoke is red, and pictures from 117943 show a
square of grey wall blocks round the foot of the Decaying Tower and across its steps.
Outcome: rooms under a tower's model are drawn by that model alone while the body is outside it. No bake, no data change.
Constraints: keep what c1ba56f609 fixed (upper house walls stand where no lid draws them).

Fact and owner: `LocalSpaces.under_shell()` says which rooms a model stands for; `WindowRoofs.undrawn()` now reads it.

## Acceptance

- From 117943 (Decaying Tower) and 120219 (Bree's gate tower) no wall under the tower's model is drawn.
- Inside either tower the walls of its rooms are drawn.
- An upper house wall with its lid taken off still stands.

## Validation

space_shell_smoke (the real map, both towers, from outside, inside and back), wall_holes_smoke (the rule, with the case
of a model arriving after the walls), see_through_smoke.

## Cause and fix

Since c1ba56f609 an inside-only wall stands wherever no lid of its building draws it. WindowRoofs.undrawn() knew lids only, and a space under a shell model has no lids, so from outside the walls of its rooms were drawn again round the model: at the Decaying Tower (seen from 117943) a square of grey wall blocks round the foot and across the steps; also Bree's gate tower from 120219. undrawn() now asks LocalSpaces.under_shell(), the rule the room views follow, and walls_state() notices a model that arrives after the walls. No bake. Checks: space_shell_smoke, wall_holes_smoke (new case), see_through_smoke.

## Independent review 2026-12-30 · fc8953b8a47f · indemma-reviewer

- reviewer: indemma-reviewer
- model: claude-opus-5-6
- day: 2026-12-30
- sha: fc8953b8a47f
- verdict: land
- check: space_shell_smoke, wall_holes_smoke
- source: indemma-reviewer hand-back message to session 927ad807, 2026-12-30
- recorded_by: 927ad807-151c-5fc8-8bcf-b5815dc2ebac

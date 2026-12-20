# 0440 — A miniature named for one tree stands in a trunk with its opening at the way
Status: accepted
Date: 2026-12-20   Decided by: the user (via the coordinator, 2026-12-04)
Tags: trees, miniatures, bake, models   Tickets: FIX.903

## Evidence
The user, 2026-12-04, on the ways into a tree drawn as miniatures (the 12-03 night plan, option (a)): "Trunk with its door".
On how the player sees in from inside: "Trunk fades when inside".

## Context
A way into a tree drawn as a miniature drew the miniature's rooms small and nothing of the tree. The edge bake gave the way a
`tree` look and a piece, but a miniature's front stands no way-in model, so the piece was read by nobody. The `tree` look also
came from any tree word among the place's room names, so a garden, a street and a forest path were read as trees.

## Decision
- A space shown as a miniature whose own name names one tree (a tree, trunk, stump, oak, pine, mallorn, an ent-home; not trees, a
  forest, a path, a garden, a place up in the branches), entered on a side, with no hand's model or icon, is drawn under a trunk.
- The trunk is an installed piece whose `entrance.looks` holds `trunk` (data/props/imported_pieces.json: a tree trunk with an
  opening at its foot), picked by the space's stored seed like every way-in piece. It is the space's `model`, as a hand's would
  be: the miniature's shell, its front and opening toward the front way.
- With the figure in one of the space's rooms the trunk is off and the rooms show, as for every shelled miniature.
- `bake/layout_py/tree_trunk.py` decides it (fact `miniature.trunk`); a hand's model or icon always wins.

## Why
The user's words above.

## Consequences
- The ways into such trees draw a trunk with its opening at the way instead of a bare miniature; their rooms are a shell's rooms
  (fact `miniature.shell_rooms`, FIX.1174): their walls show only from inside.
- A shelled miniature lays no land rooms of its own, whether its model is a hand's or the trunk (`layout_land.land_rooms_by_rule`).
- Open: the edge bake's `tree` look still reads any tree word in a place's room names; for a miniature it no longer decides what is
  drawn, but for a place drawn at a way it still picks the model.
- Refines 0023 and 0127 for trees; consistent with 0432 (a room up a tree is its tree model from outside, its deck inside).

## Sources
FIX.903; bake/layout_py/tree_trunk.py; tests/test_tree_way_trunk_door.py; tests/space_shell_smoke.gd; the coordinator's
decisions, 2026-12-04.

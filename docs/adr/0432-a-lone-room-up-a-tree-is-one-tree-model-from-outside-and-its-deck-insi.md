# 0432 — A lone room up a tree is one tree model from outside and its deck inside
Status: accepted
Date: 2026-12-19   Decided by: the user (via the Laptop stabilization session)
Tags: trees, bake, models   Tickets: FIX.1120

## Evidence
The user, 2026-12-19, on the flat leaf slab floating over Sandy Ground (1158), which is room 1379 Up in a Tree:
"The upper platform should not be visible at all, i guess. We probably need some special tree model, well sized one, with a
platform in its branches. When you go up, the model is hidden and the platform shown instead."

## Context
A room up a tree over open land drew a 16 m square plank deck at its storey with straight 16 m leaf hedges along every side
(the bake's side canopy, `bake/side_pieces/side_canopy.py`) and a second crown from the game (`RoomTrees.build_tree_crown`).
From outside it read as a flying platform. Two writers drew the crown.

## Decision
- A lone room up a tree is a room the bake draws up a tree (found.json `bake.aloft`) with no other such room in a cell beside it
  on its storey nor stacked over or under it. `bake/room_rules/aloft_tree.py` decides it, once, for the side stage and the room facts, and is the one reader of found.json `bake.aloft` for both.
- Such a room is drawn from outside, and from the room below, as one tree model with a platform in its branches: the piece named
  by `data/props/aloft_tree.json`, scaled so its platform meets the room's deck. The side canopy lays no leaves round it and its
  deck is hidden.
- With the figure in that room the model hides and the deck shows (`RoomTrees.show_up`, from `WallFade.update_tree`).
- Every room up a tree has one crown writer: its tree model, or else the bake's side canopy. From inside, see the amendment of 2026-12-26.
- While the named piece has no row in data/props/imported_pieces.json no room is drawn as a tree model and the rooms keep the
  canopy and the deck, so a requested model drops in by being installed under the name in `data/props/aloft_tree.json`. The
  room facts step and the side stage both take `data/props/aloft_tree.json` as an input and the side stage keys its kept
  pieces by the model and the kept areas, so the two never go stale apart.

## Why
The user's words above: the platform must not be seen from outside, a well sized tree with a platform in its branches shows the
place, and the platform is what the figure stands on inside.

## Consequences
- The game's runtime crown (TreeCrown, TreeLeaves) is removed; rooms up a tree beside another keep the side canopy and the game's
  trunk and boughs.
- The model: `houses_treehouse` was looked at off screen on 2026-12-19 and does not fit (a cabin with a door on its platform,
  bright leaves); `building:tree-platform-eriador` is requested in docs/model-requests.md and waits on the user's yes on the price.
- Consistent with FIX.903 (a tree way drawn as a miniature is a trunk with its door that fades as a roof when the figure is inside).
- Lorien keeps the mallorn: the areas in `data/props/aloft_tree.json` `kept_areas` (Lorien, the Lorien Surroundings) are never drawn as the model (the user, 2026-12-19: "Yes, Lórien too", then "or wait, keep the mallorn").
- The model is scaled so its platform meets each deck (the user, 2026-12-19: "ok, do the scaling.").

## Sources
FIX.1120; data/props/aloft_tree.json; bake/shared/aloft_tree.py; src/runtime/rooms/room_trees.gd; docs/contracts/facts.json
`tree.aloft_model`.

## Amended 2026-12-26 (MAPEDIT.1536), decided by the user
On pictures of the new deck with the game's trunk and four boughs: "The platform - i do not really like this side "antennas", lets
stick to just one central branch?" and "I mean the main branch or main piece of the tree in the middle of the room, that one stays
and may be bigger fuller and be the ceiling fir the room, if needed - tree goes futher up and covers the sky etc".
- The game's trunk and boughs are gone. Every room up a tree stands in one whole tree (`RoomTrees.build_tree`,
  `data/props/deck_tree.json`): its trunk through the deck beside the middle, clear of the stairs and the middle lines, its crown
  over the room. In a lone room it shows with the deck while the figure is inside.
- The side canopy stays the leaves round the deck's sides; this crown is the roof. A tree the room's words name is this tree and is not
  drawn again; the tree in the middle of the room under it stands there and hides while the figure is up here. A tree a hand
  stood is kept. The trunk is never cut open for the camera, only the leaves are
  (the user, 2026-12-26: "Keep it whole. Trunk never opens; it can hide your character from a few camera angles").

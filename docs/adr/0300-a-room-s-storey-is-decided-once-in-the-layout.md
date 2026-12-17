# 0300 — A room's storey is decided once, in the layout
Status: accepted
Date: 2026-12-09   Decided by: the user via the coordinator (the bug hunt's brief)
Tags: bake, layout, architecture   Tickets: none (hunt lane edgesgate, roads_smoke 8237-8238, 8238-8239)

## The user's words
> Most impotantly - look for the root causes! always try to fux the root cause. To make sure the bug will not happe
> anywhere else in different form. [...] This shows weaknesses in the original design. Watch out for that.

## Context
The bake's room steps (layout_rooms, then edges, sides and the room facts) laid the map out with the height story off. The story
(bake/story.py) then decided which rooms the layers put off storey 0 without a reason, set them to storey 0, halved a room dropped onto a
held cell, and wrote that to heights.json; the layout that writes layout.json read heights.json and applied it again. So the room steps
decided on a layout the game never draws: on the 2026-12-09 trial bake 11 rooms stood on another storey and 2 more on another rectangle
than their edges, sides and room facts were made for (bake/tools/layout_pieces.py counts them: 13).

## Decision
The storey rule is part of the layout: tools/found_gd/layout/storey_rule.gd decides and stands the rooms at the end of every lay-out
(LayoutSpaces.apply_spaces()), from the layers, the hand's height statements and the storey decisions of bake.json alone. It reads no
land and no earlier bake. The story takes the decision from the settle input (`storeys`) to report it in heights.json; it moves no room.
Nothing reads heights.json to place a room.

## Why
One fact, one writer (ADR 0212). The rule's inputs never needed the land, so nothing forced it to run after the room steps.

## Consequences
- bake/story.py story_storeys(), story_squeeze(), apply_story_storeys() and bake/layout/story_storeys.gd are deleted; so is the settle's
  shift of realised rooms after a dropped front room (the layout stands the spaces again itself).
- The rule's world is the layout's: the rooms of the world's frame that are no realised room of a space. The story's was the solve's body
  (the main body less the spaces and the knowledge layer's absent rooms); on the 2026-12-09 map the two give the same decision but for the
  name of the first occupant of one kept room.
- A made-up map's layout drops its rooms too, as the game's would.
- The bake's verify holds it: check `layout_pieces` (data/count_bands.json), 0 rooms.

## Sources
<storage>/tmp/hunt/edgesgate.md (2026-12-09), tests/storey_rule_smoke.gd, bake/tools/layout_pieces.py.

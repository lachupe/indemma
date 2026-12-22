---
id: "PERF.210"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.210 — Code-made props use Godot's default spheres and rings: a bread shelf is 84,480 triangles
## Goal and scope

Request: the Performance session, 2026-12-22, status board 1922319dab61, not the user: "One ticket for the bread shelf's 84,480 triangles (a code-made shelf: what in it needs them, and which other code-made props are over 5,000 triangles; a list by reading or from your logs, no run)."
Outcome: a code-made prop holds as many triangles as its size on screen needs. Found while measuring PERF.205.
Depends on: none. Not refined yet (skill indemma-refine before work starts).
Constraints: to be settled in refinement.

Fact and owner: to be looked up in refinement; the shapes are made in src/runtime/render/shape_library.gd.

## Acceptance (proposed)

- No builder can ask for a round shape without its size deciding the segments; a test counts triangles per built kind.
- The kinds in the list look the same from the play camera (pictures before and after, only when asked for).

## Validation

To be named in refinement.

## Cause and list, 2026-12-22 (PERF.205 fixer, by reading and from its logs; nothing run for this)

`RoomObjectView.sphere()` names no segments, so every ball is Godot's default sphere, 64 by 32: 4,224 triangles, for a 2 cm seal as for a haystack. `shapes.torus()` without segments is 4,096. Cylinders are given 16 segments and cost little.

Checked against the timer log: the bread shelf's loaves mesh held 84,480 triangles, exactly 20 loaves of 4,224; the rope 12,288, exactly 3 rings; the key rack 65,920, 16 rings and 32 boxes.

Balls and rings alone, counted from the builders (object_variety.gd, object_view.gd), so each prop has a little more:

| prop | shapes | triangles |
|---|---|---|
| produce | 28 balls | 118,272 |
| bread_shelf | 20 balls (loaves) | 84,480 |
| key_rack | 16 rings (key bows of 3 cm, a padlock's hoop) | 65,536 |
| fish_rack | 13 balls | 54,912 |
| apothecary_shelf | 12 balls | 50,688 |
| jewel_case | 8 balls, 3 rings | 46,080 |
| cauldron_fire (`fire` only) | 10 balls | 42,240 |
| gorse | 10 balls | 42,240 |
| bones (`skull`) | 6 balls, 4 rings | 41,728 |
| campfire | 8 stones; embers not counted | 33,792 |
| flowers | 9 balls | 38,016 |
| bread_oven | 7 balls, embers | 33,792 |
| pool | 6 balls | 25,344 |
| scroll_rack | 5 balls (seals of 2 cm) | 21,120 |
| mushrooms, cocoon comfort (hanging) | 4 balls | 16,896 |
| gibbet | 4 balls | 16,896 |
| roots | 4 rings | 16,384 |
| cauldron | 3 balls and a half | about 14,800 |
| butcher_block, hay, cocoon comfort (ground) | 3 balls | 12,672 |
| rope | 3 rings | 12,288 |
| training_dummy | 2 balls | 8,448 |
| shackles | 2 rings | 8,192 |

Not known: which of these are still drawn (many kinds have a pack model instead, and the built shape is only the stand-in), how often, whether they have distance levels, and what they cost the card. Capsules also use Godot's default segments and were not counted. Builders outside the two files were not counted.

Direction, not yet refined: the segments follow the size of the shape in one place (`ShapeLibrary`), so no builder can ask for a default ball again; not a number per prop. The look of the larger ones (dome, haystack) needs a picture check.

## Handoff / resume

Updated: 2026-12-22
Implemented: nothing
Next action: refine
Blockers / unverified: the "Not known" lines above

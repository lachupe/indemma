---
id: "FIX.2318"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Fornost reshaping"
topic_plan: "self"
fast_check: "test_way_heights.py"
deep_check: "Check open and blocked columns and the supporting terrace slab on level 3"
verification: {"visual": "Climb the aligned ladder from the east landing to a supported roof with a clear hole"}
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
stage: "in-progress"
branch: "mapedit/fornost-east-29"
worktree: "mume3d-fornost-minas"
assignment: {"session": "01a2bf6d-e61c-7123-83cc-695339a64851", "name": "Fornost reshaping", "machine": "archalpha", "worktree": "mume3d-fornost-minas", "branch": "mapedit/fornost-east-29", "started": "2026-12-29T13:08:16Z"}
---

# FIX.2318 — Support a two-storey ladder and masonry below a linked tower roof
## Goal and scope

The user, 2026-12-29, “Also, Keep the towers at the gate same height. just make the eastern higher as well” and “Ok, continue”. MAPEDIT.1634 moves 17856 to level 3 above 17855 at level 1. Support that unobstructed climb and the wall top slab in the general vertical way and terrace rules. The recorded layout governs the rise.

## Acceptance

- Join a clear pair in a two-level column, keeping a 9.2 m reach at both ends despite float rounding and the opening through the masonry.
- Keep an occupied intermediate level out of that rule and leave ordinary one-storey links and unrelated roofs alone.

## Validation

Capture rooms: 17855, 17856
tests/test_way_placement.py, tests/test_way_heights.py, tests/test_way_columns.py and upper_storey_town_smoke after the combined bake. Check the rooftop and ladder hole from both directions.

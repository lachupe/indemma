---
id: "FIX.1199"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1199 — A hidden door's cover is cut from its own face's wall (course, hedge, cave rock), never a stretched kit piece or a plain block
## Goal and scope

Request: the user, 2026-12-16: "Another important tickets were the exits: exits down and doors". Reports (verbatim): "huge slab is back. to the north" (MAPEDIT.1385, 3029), "sqaure slab instead or \"rootdoor\"" (MAPEDIT.1391, 6859), "wtf is this quare block again?" (MAPEDIT.1410, 106590), "what is this block to the west before curtain?" (MAPEDIT.1429, 5617).
Found by FIX.1192's refinement (<storage>/ticket-analysis-1216/way-1192.md): these four are hidden SIDE doors, not ways up or down. With Discovery on, an unfound hidden door's cover is a kit wall piece stretched over the doorway, chosen from the kit's record (bake/edges/way_sides.py cover_of()), not from the face's own wall (a drystone course at 3029, cave rock at 6859 and 106590), so it reads as a slab; and WayObject.cover_node() and the last else of leaf_node() fall back to a plain block, against ADR 0297.
Outcome: an unfound hidden door is closed by the wall its face actually stands in (the same course, hedge or rock, continued across the doorway), never a stretched kit piece and never a plain block; found, it opens as the door its words name.
Depends on: FIX.794 (WayObject, the one drawer of a way's leaf; its branch edits leaf_node()), FIX.1192.
Constraints: ADR 0297, ADR 0327, ADR 0212 (one fact, one writer); needs a bake (cover_of() is in the bake).

Fact and owner: way.lid / the cover's fact: look up with tools/facts.py who bake/edges/way_sides.py when work starts.

## Acceptance

- A rule test: for every hidden door, the cover's mesh and look are the face's own wall's (the stretch owner's course), and no plain-block fallback exists (a forbid in facts.json).
- With Discovery on, 3029 north, 6859 east, 106590 east and 5617 west show the wall continued across the doorway; found, the door.

## Validation

Unit test on synthetic faces (bake) and a fast smoke on WayObject; pictures of the four rooms after the bake with Discovery on.

## Decisions and evidence

Filed 2026-12-16 by the Stabilization session from FIX.1192's refinement (way-1192.md). Duplicate check: task_index.py find "secret door cover", "hidden door wall cover", "cover_of": no open hit.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after fix/794-open-leaf-1216 lands, make cover_of() read the face's stretch owner and delete the plain-block fallback
Blockers / unverified: FIX.794's branch must land first (same drawer)

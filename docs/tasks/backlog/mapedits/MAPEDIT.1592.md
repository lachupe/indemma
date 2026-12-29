---
id: "MAPEDIT.1592"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Fornost reshaping"
verification: {"visual": "Both alley mouths line up with one narrow street, both adjoining doors remain reachable."}
topic_plan: "self"
fast_check: "Compare all shared intervals, collisions and exit widths in the changed block."
deep_check: "Inspect both approaches, the council and library doors and exterior preservation."
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
stage: "in-progress"
branch: "mapedit/fornost-city-1229"
worktree: "mume3d-fornost-city29"
assignment: {"session": "01a2bf6d-e61c-7123-83cc-695339a64851", "name": "Fornost reshaping", "machine": "archalpha", "worktree": "mume3d-fornost-city29", "branch": "mapedit/fornost-city-1229", "started": "2026-12-29T02:54:50Z"}
---

# MAPEDIT.1592 — Fornost city — straighten Narrow Alley between Market Square and Arnor Square and keep the shop and library entrances clear

## Request

The user, 2026-12-29, Fornost reshaping: "And go deep on the coty issues. There is a great twisted street, for example. Look for solutions, fix issues and bugs" and "With the walls, terrain if needed, but keep changes internal".

The two ends of Narrow Alley 3918 each miss its centre by 4 m in opposite directions. The connection from Market Square 3919 to Arnor Square 3894 is the one staggered narrow street found in the city. Preserve the expressly described turns elsewhere.

## Acceptance

- Both openings line up with the narrow walk through 3918. Keep the library 3917 and council 3884 entrances reachable and preserve both square approaches.
- No changes to exits, outdoor miniature, frame, gate, walls or terrain beyond this block.

## Validation

Capture rooms: 3918, 3919, 3894

Inspect the full street from both squares, Guild Street and the adjoining buildings. Compare every affected shared edge and check for overlap and lost doors.

## Edit and acceptance

Room hand positions via tools/place_by_hand.py in space:fornost-erain. Keep y, storey and outer edges. Transfer the east half of Guild Street 3895 to Arnor Square 3894, and the west half of 3885 to 3919. Undo by reverting these four hand rows to the parent of the ticket commit.

## Result and handoff

Pending verification.

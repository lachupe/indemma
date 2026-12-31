---
id: "FIX.2164"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.2164 — Things hung by hand on a kit wall keep a fixed distance and float or sink when the bake changes the wall piece
## Goal and scope

Request: found by the independent review of FIX.2113 (Rivendell pavilion ivy) on 28 Dec 2026, not reported by a player.
Outcome: a thing hung by hand on a kit wall sits on the drawn face of that wall, whichever piece the bake puts there, as src/runtime/rooms/prop_anchor.gd already does in cave rooms.
Constraints: anchored hand rows are exact by contract (src/shared/rooms/prop_plan.gd:36), so this changes that contract for up to 411 hand wall rows: count them and list what would move, before building.

## Acceptance

- Hand-hung things on kit walls touch the drawn face; the rows that move are listed with their distance, none moves along the wall.

## Validation

Checks: test_rivendell_interiors.py stays green; a new test with a standing panel and a lining.

## Decisions and evidence

Review: storage/bugfixing-ten-1227/review-2113.md. FIX.2113 moved four rows by hand; the margin on the west side is 1.1 cm.

## Handoff / resume

Updated: 2026-12-28 (CET)
Implemented: nothing
Next action: the count

## Note 2026-12-31

31 Dec, counted, nothing built: 567 hand-hung wall rows, 504 measured; 163 float in front of the drawn face, 78 stand wholly behind it, 153 cross it, 110 touch within 2 cm; 29 of the floats lie more than 1 m off and are probably wanted. By a Python model, no picture. Table: storage/topics/bugfixing-1230/w10-hung-things.md. Next: pictures of the ten worst behind the wall and the ten worst floats, before any rule.

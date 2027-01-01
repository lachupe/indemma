---
id: "FIX.2164"
kind: "fix"
status: "parked"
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

## Note 2026-12-31

31 Dec, twelve pictures (storage/topics/bugfixing-1230/w10-sheet.jpg) contradict the count. Of the seven rooms said to be wholly behind the wall, six show their things plainly on the wall (9316, 9318, 9317, 9241, 9242, 7881): these are cave rooms, where prop_anchor already seats a thing on the drawn rock, which the Python model left out. The five floats pictured are things that stand on the floor and look right. Only 66717 west shows nothing where soot scrawls should be: a built wall, or soot too dark to see; not decided. So no general rule and no change of the 567 rows. Next, when it fits: count again without cave rooms, look at the built walls that remain, 66717 first.

## Note 2027-01-01

Decided 1 Jan 2027 by Bugfixing, not by the user: hand-hung things stay as they were placed. A rule that seats them on the drawn face would move 207 of the 322 rows that could be measured by more than 3 cm, and the twelve pictures show them right as they hang. A single one that is seen floating or sunk is mended in its own row. Reopen with a picture.

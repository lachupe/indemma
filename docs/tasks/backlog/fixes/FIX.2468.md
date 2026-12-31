---
id: "FIX.2468"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_wall_owners.py passes with one case per class and no laid piece changes"}
topic_plan: "self"
fast_check: "tests/test_wall_owners.py"
deep_check: "bake.tools.house_walls_census before and after on one world"
---

# FIX.2468 — Wall owners know town walls, open-air buildings, planned houses and rooms outside town frames
## Goal and scope

Request: the user, 31 December 2026: "B) properly assigning walls?" and "I guess double check everything" (relayed by the lead, 14fb6c796d25); the lead made this the one writer of the wall owner rule (1e37ad7269fd).
Depends on: FIX.2463
Fact and owner: side.house_wall_owner, bake/side_pieces/wall_owners.py:WallOwners

Follows FIX.2463; source: House Kit New's list of 31 December 2026, message a6338db197a3, reports <storage>/topics/bree-check-1231/{world,lorien,vale,dol-guldur}/REPORT.md. Measured on the world of the bake1231b bake (45f5fd1905): 1154 judged sides, 268 without an owner.
1. A town's own outer wall is an owner (26 sides, 24 in Tharbad).
2. A room that is itself built under the open sky is its own class, reported apart and never called right by the rule: the face says cause building, built, by the room itself (about 121 sides). A garden or terrace walled by a hand style falls in the same class, so its walls stay a finding.
3. The planned houses of data/house_kit/street_plots.json are owners on the side they stand on (11499 east, 11523 west, 11527 east).
4. Sides that rest on the town ground alone are their own class (42).
5. The census also counts built sides of rooms outside town frames (2916), as a report, not as a ratchet. No wall is opened, removed or moved by this ticket; the laid pieces stay the same. Not here: hand rows and planned houses in the cities (House Kit New); room_town.gd street_plot() dropping a planned house silently.

## Acceptance

- The house walls census names each of the five cases by its own class.
- No piece the bake lays changes.

## Validation

Test only: tests/test_wall_owners.py (one case per new class), the census on one world before and after (every side keeps its place in the count, none disappears), and a lay in memory of Rivendell, Tharbad and the Grey Havens with 0 pieces changed.

## Decisions and evidence

House Kit New's list and the lead's order, both named above. Work starts after FIX.2463 is handed over.

## Handoff / resume

Implemented: nothing yet
Next action: branch on top of FIX.2463 once it is handed over

## Handover 2026-12-31

Not started. Handover in <storage>/topics/raised-decks-2457/HANDOVER-1231.md.

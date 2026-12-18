---
id: "FIX.1238"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1238 — In an instance, a click on a door picks the region label (Lhun Valley) behind it; region marks stay drawn while zoomed well in
## Goal and scope

Request: the user, 2026-12-17 20:29 UTC, from their install 86c4c606 (request 9a6da16ab024d823fb290aa494be9bb4, Dark Alcove
891), verbatim: "I cannot click on the door, it selects the Lhun Valley instead. Remove this marks while in the instance and
zoomed well in"
Picture: `<keep>/finds/request-pictures/9a6da16ab024d823fb290aa494be9bb4.webp`. An orbit view from above the small cave room
891 inside its rock; the character stands in the room; the door's name "scree" is drawn over the doorway at the room's back.
No region mark is visible in the picture itself; the click went to "Lhun Valley".
Outcome: (1) a click on a door (or anything of the room) inside an instance reaches it, never a region label or mark of the
outside map behind or over it: find the one place that orders click targets and fix it there; (2) the outside map's region
marks are not drawn (and not clickable) while the player is in an instance and zoomed well in. Which marks "this marks" are is
read from the client at that view (region names, the door's name label, or both); record what was found.
Depends on: none known.
Constraints: one click-target order, no per-room exception; tests guard the rule.

Fact and owner: <to find: `tools/facts.py who` for click picking and for region marks' visibility>

## Acceptance

- In 891 (an instance), zoomed in, a click on the scree door selects the door, never Lhun Valley.
- While in an instance and zoomed well in, no region mark of the outside map is drawn or clickable.
- A rule test: a room's own pickable (door, way) wins over a region label at the same screen point.

## Validation

<route with tools/task_index.py route>; a picture of 891 zoomed in with the click result after the fix.

## Decisions and evidence

Filed by the Stabilize session from the user's request, 2026-12-17. The neighbouring request on the same room (the scree
cover not filling the doorway) went to FIX.1199's Covers.

## Handoff / resume

Updated: 2026-12-17 Europe
Next: a fixer finds the click order and the marks' visibility rule.

## Reconciled 2026-12-18 (Stabilize)

Waiting (stage gate), not landed and not handed over yet. fix/1238-door-click-instance-1217 @
1dee8aa7e4b5b10d4232e1bb29fa738115164992 (game and tests, no bake). Review: <storage>/ticket-analysis-1216/review-1238.md, re-review
LAND. Needs its PLEASE LAND to the coordinator. After landing: a picture of 891 zoomed in, a click on the scree door picks the door.

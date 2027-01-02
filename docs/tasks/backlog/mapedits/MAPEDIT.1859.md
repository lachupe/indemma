---
id: "MAPEDIT.1859"
kind: "mapedit"
status: "open"
priority: "P3"
area: "geometry/presentation"
renamed_from: []
owner: "bugs-water"
verification: {"visual": "7131 has no tree in the river and 105228 no bush in the air, after the bake"}
topic_plan: "self"
fast_check: "the growth-at-water test named at review"
deep_check: "pictures of 7131 and 105228 after the bake"
implementers: ["bugs-water", "e093e5f8-8aca-458c-b34c-d25e6a3335c5"]
stage: "in-progress"
branch: "mapedit/water-bake-0102"
worktree: "bugs-water-0102-857786"
assignment: {"session": "e093e5f8-8aca-458c-b34c-d25e6a3335c5", "name": "bugs-water", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugs-water-0102-857786", "branch": "mapedit/water-bake-0102", "started": "2027-01-02T08:05:39Z"}
---

# MAPEDIT.1859 — Small faults at water: a tree stands in the river at 7131, bushes hang at 105228

## Acceptance

- 7131: no tree stands in the river.
- 105228: no bush hangs in the air.
- The rule holds for every room beside or over water, not only for these two.

## Validation

Pictures of both rooms after the bake, and a count over the whole map.

## Found by the map edit session, 2027-01-02

Seen in pictures of 2027-01-01 while MAPEDIT.1819 (water under bridges) was checked.

## Request 2027-01-02

Capture rooms: 7131, 105228 Request: the map edit session's own find in pictures. A tree stands in the river at 7131, bushes hang in the air at 105228. Solve it for growth at water as a class.

## Split by cause 2027-01-02

7131, the pine in the river: FIX.2550, the client's forest filler did not ask the drawn water. No bake.
105228, the bushes in the air: FIX.2552, the side step grows hedges on the open sides of a bridge in a place of its own. It lies in bake/side_pieces and needs a bake.
This ticket is done when both have landed.

## Note 2027-01-02

Correction 2027-01-02: the pine in the river at 7131 is room 7134's own tree (rooms layer), not forest filler. See FIX.2550.

## Note 2027-01-02

105228 is not covered by the rule of FIX.2550 (what grows on land asks the drawn water). That rule acts on a room's own props in PropLand, and only in rooms of open water. 105228 and 105229 are INDOORS and have no baked props (look.baked_props is null in rooms.json.gz). What hangs there are 30 thickets and tufts of side_pieces.bin in the frame space:rivendell-2, on sides of 105229 whose record says open_by bridge. So 105228 needs FIX.2552 in bake/side_pieces, with a bake. 7131 needs FIX.2550, without one.

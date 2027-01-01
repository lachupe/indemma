---
id: "FIX.2515"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The doorway seen from the room is clear of its own roof"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "tests/test_whole_houses.py measures the eave of the inside plans"
deep_check: "A walk through each example with the camera watched on the matching build"
track: "House kit"
---

# FIX.2515 — Inside a country house the eave of its own roof hangs before the doorway
## Goal and scope

Request: found while the eaves outside were mended (FIX.2496). Standing in the room of a country house, the eave of the room's own roof hangs before its doorway. At 101801 the eave stands at about 2.16 m and the opening at 2.7 m.
Outcome: the doorway seen from the room is clear of its own roof. The outside houses (FIX.2496, FIX.2513) are not part of this.
Constraints: the architect, 2027-01-01: walking clearance and the camera come first. Look at those before changing a shape. The look of the whole house comes before a fixed headroom (the user, FIX.2496). An overhang stated in a house's own form stays as it is.

Fact and owner: house.whole_house, tools/house_lab/whole_plan.py (`inside()`); the measure is `cleared()` in tools/house_lab/door_view.py. The wall height inside comes from `tall` in data/house_kit/whole_forms.json.

Examples, with the lowest edge of the eave before an opening of 2.7 m:

| doorway | eave, m |
|---|---|
| 101801 north, 438 west, 9547 west | 2.1 to 2.2 |
| 103449 north, 119768 north, 4750 south, 8558 west, 973 east, 18767 north | 2.2 to 2.3 |
| 113080 west, 113693 east, 3079 east | 2.4 |
| 112678 north, 113702 south, 18769 south | 2.5 |
| 10960 west | 2.7 |

Capture rooms: 101801, 438, 103449, 3079

## Acceptance

- The player figure walks in and out of each example without meeting the roof, with the door open.
- The camera neither catches on the eave nor looks into the underside of the roof while walking through, in both directions.
- Only then the look: from the room no roof hangs before the opening or its frame.
- Inside and outside stay one house: same ridge, windows, doorway place, hearth and furniture. Every state of a front is treated alike.

## Validation

Fast: tests/test_whole_houses.py with the eave measured on the inside plans too. Deep: tests/whole_house_smoke.gd and a walk with captures at the example rooms on a matching build.

## Decisions and evidence

Measured from the stored inside plans on fix/2496-doors-eaves-0101. Nothing was seen in the game yet.

## Handoff / resume

Updated: 2027-01-01 CET
Implemented: nothing
Next action: walk the examples and watch the camera, then bring the architect the choice between a higher room wall and a shorter inside eave.
Blockers / unverified: whether the roof is drawn at all where the camera stands in the room.

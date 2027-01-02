---
id: "FIX.2546"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2546 — A dark hole with torn ground beside the keep of Fornost: open ground given to the cellar's rock
## Goal and scope

Outcome: the ground west of the keep at 3769 is whole.
Fact and owner: bake/side_pieces/frame_land.py (the bake's land of a place of its own)

## Request and cause 2027-01-02

Capture rooms: 3769, 3773

Request: FIX.2533, "3769/3773: torn terrain and a dark hole west of the keep".
Cause, read from the live world's frame_land.bin: in space:fornost-erain 218 points of open ground, cells x 225.5 to 227.5 and y -6.25 to -4.5, have kind ROCK, storey -1 and height -4.6 beside ground at 0. The client draws no land over ROCK, so a hole stays and the surroundings show through it as torn triangles. The rooms beside it on storey -1 are 17731 and 17732 (hand rows mm:17731, mm:17732). frame_land.py spreads each room's floor over the ground around it, and the lowest neighbour wins (np.fmin), so the cellar takes the open ground west of itself although the room over it stands at 0.
Rule to hold: ground under the open sky takes its storey from a room that stands on the ground, never from a room under it.

## Acceptance

- From above at 3769 the ground west of the keep is closed and level with the ground around it.
- The cellar rooms 17731 and 17732 keep their rock when their own storey is shown.

## Validation

A rule test in tests/test_frame_land.py; one view of 3769 from above after the bake.

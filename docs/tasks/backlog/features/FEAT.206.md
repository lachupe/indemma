---
id: "FEAT.206"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.206 — A waterfall down a room's own closed side, with no partner room (The Waterfall 17396, MAPEDIT.517)
## Goal and scope

A waterfall drawn where a room's words put one against its own closed side, with no room across that side and no
water room beside it: a small fall down the rock face into a pool or stream in the room. The case: The Waterfall
17396, a cave room in the world since MAPEDIT.343 ("The cave ends in a small waterfall, with rocks preventing anyone
from following the stream on its way southwards"); its only exit is east to The Cave by the Spring 17395 ("Further in
the sound of falling water can be heard"). Today src/runtime/world/waterfalls.gd draws a fall only between two rooms
where the drawn ground drops (`partner` across, down or up; MIN_DROP 1.2), and none where neither room is water and no
stream channel is painted, so the overlay's `waterfall` entry cannot give 17396 one.
Paths: src/runtime/world/waterfalls.gd, the `waterfall` field of src/shared/map/overlay_schema.gd (a new partner,
e.g. "wall": the fall hangs from the closed side's top into the room), data/overlays/readings.json (the hand entry for
17396, after the feature).

## Acceptance

- A `waterfall` entry with the new partner on a closed side draws a sheet down that side's face into a pool at its
  foot inside the room, a stream's width, in the muted look of the other falls; no sheet on a side with a way.
- The Waterfall 17396 shows its fall on its south side (the stream leaves south through the rocks).
- Existing falls are drawn as before.

## Validation

A focused smoke over the overlay schema and Waterfalls.place() for a wall fall (a closed side, a side with a way);
an off-screen capture at 17396; `tools/quick_gate.sh --auto`.

## Decisions and evidence

From MAPEDIT.517 (the user, 2026-11-07, at 17396: "waterfall is missing!"); batch B's look (outcome in
docs/tasks/backlog/mapedits/MAPEDIT.517.md): no water room within a cell of 17396, so no partner-based fall fits.

## Handoff / resume

Updated: 2026-11-07 (CET)
Commit: none
Implemented: nothing yet
Validation: none
Next action: design the wall partner in Waterfalls.place()
Blockers / unverified: none

## Map-edit package 2026-12-21

MAPEDIT.517, 17396 south: "waterfall is missing!" (2026-11-07). A stage note says a commit of this feature is on main. Check the room on a fresh picture first; if the fall is there, both can close.

Capture lines: `m517:17396:side:south`

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.

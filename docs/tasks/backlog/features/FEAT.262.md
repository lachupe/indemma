---
id: "FEAT.262"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
track: "House kit track"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted caves list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.262 — Instance land 5: Moria and underground water: opt-in streams, lakes into darkness, falls, a cave-water material
## Goal and scope

Step 8 of the study's order (bake+game, M-L), plus its step 0 small fix. space:moria is one frame (78x61 cells, storeys -9..15, 1366
rooms, 1363 underground; 64 water rooms plus about 20 with water only in the words). frame_land.py makes no body from underground rooms and
has_land() leaves underground columns to rock; water.json has no Moria room. Decided by Fable:
- Underground water is opt-in per room (a reading or a water.json entry, kind lake, stream, torrent or pool), never inferred frame-wide.
- Streams: a narrow sheet a small drop under the floor, joined along water exits, flow from the words ("flows west from Mahal's Wells").
- The lake 37364: a pebble shore class, the sheet running 8 or more cells past the room's open side, fading into the cave's dark; not a
  walled pond.
- Torrents ("pitches over a deep descent"): waterfall overlay entries.
- A dim cave-water material, unlit by sky and sun, with an albedo floor so it never goes black (the lava_pool lesson).
- Wells, trickles and drips: props or decals only.
Step 0's small fix: underground frame land takes the cave's darkness (the pale unlit patches glowing outside Moria's walls in 37364).

## Acceptance

- Underground, no frame-land pixel is brighter than the lit room floor.
- Every opted-in room has a sheet; water is distinguishable from the floor (a minimum contrast) and never under the albedo floor.

## Validation

preview_bake.sh with one capture of 37364 and 37571; a python check that every opted-in room has a sheet; quick_gate.

## Decisions and evidence

Source: the instance land study `storage-notes/instance-land-2026-11-12/REPORT.md` (ThinkPad worker, 2026-11-12; design calls by Fable, user asleep), its BEFORE captures
`storage-notes/instance-land-2026-11-12/captures/<room>-play.png` and `-wide.png` (1732, 1618, 1651, 11530, 11595, 7989, 13246, 37364, 37571) and its plan-view mock-ups
`storage-notes/instance-land-2026-11-12/mockups/*.png` (sketches from frame_land.bin, mockups/mockup.py: not bakes; no heights, levels or look).
Today (37364, 37571): the "vast underground lake" a black pond inside four walls, pale patches outside the walls, a black void beyond; the
stream dark wall-boxed sheets. Missing pieces: the opt-in body in frame_land, the cave-water material, the flow, the fall entries, a
well-mouth prop (Pool_Rock_Rim exists for pools), the cave-mouth-at-water entrance (FIX.425).

## Handoff / resume

Updated: 2026-11-12 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none yet
Next action: the step 0 darkness fix can go first, alone; the water after FEAT.261
Blockers / unverified: none

## Retake 2026-12-03 (the coordinator's capture, <storage>/instance-land-1203/37364-wide.png)

Moria 37364 Subterranean Lakeshore still shows a pale lit patch at the left of the wide view (the study's "glowing pale patches outside
the walls", step 0), and the lake is still a walled pond. The step 0 rule stands: underground, no frame-land pixel brighter than the lit
room floor; first check whether the patch is frame land at all (Moria's frame has no land of the bake's: a frame of underground rooms
only), else the surround's ground. Noted by UI Fixes with the plan refresh (<storage>/instance-land-1203/PLAN.md).

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked. Nothing built. Stage 6, with the lake's own place; the lake 37364 was a walled pond on the pictures of 3 December. A small first step (pale patches) may go earlier. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).

## Dependency taken from this record's own text, the water part; the step 0 darkness fix can go alone (2026-12-25)

Depends on: FEAT.261

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted caves list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.

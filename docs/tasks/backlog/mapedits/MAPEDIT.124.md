---
id: "MAPEDIT.124"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.124"
owner: "unassigned"
requested_at: "2026-10-25T22:00:00Z"
closed: "2026-11-02"
---

# MAPEDIT.124 — Eagle's Eyrie 8173: levitating, the up exit at the room's own height

## Request and captured context

Filed from the coordinator's relay (2026-10-25, the user's in-game screenshot), words verbatim:

- "Not sure how this happened. This is a miniature. I am levitating. Exit up from this one is at exactly the same height as
  this room, it seems"
- Then: "I think I like the idea of placing this strange area this way, but it breaks up&down exits and somehow char is
  levitating"

Room: 8173 An Eagle's Eyrie (Misty Mountains; exits east and a hidden [up] "twigs"); its words: "This wide shelf houses an
eyrie ... The nest itself is foul". It is a room of space:a-steep-slope (22 rooms, 8165-8180 and 8188-8193), a hand miniature
(MAPEDIT.50, tools/place_by_hand/mapedit50_steep_slope.json) whose rooms all stand on storey 0 at MMapper's relative places.
Screenshot: the figure stands in the air over the land, the room's floor is not drawn (only a row of stepping-stone slabs and
the rock ring), an up arrow next to the figure.

## Scope (the user)

Keep the area's placement and layout as they are. Fix only the up/down ways (each with its own height: the up room above the
shelf, the ways reaching their rooms) and the figure standing on the drawn floor. Probably the family of MAPEDIT.120-122
(floor not drawn in a raised miniature).

## Status

Branch mapedit/mrequests-1025 (2026-10-25), stopped early on the coordinator's budget call; before captures in storage/tmp/mrequests-1025/before/ (m110..m124 orbit/eyes views). Nothing applied yet.
- Not diagnosed yet. MAPEDIT.50 flattened every room to storey 0, so the up room stands level with 8173; the up room needs its
  own height (a height statement, `mheight above 8173`, or a per-room raise), never a move of the layout.

Round 2026-10-26, branch claude/mapedit-120-124-floors-f4c9d5 (worker for MAPEDIT.120-124), fixed in code, no bake:
- Cause (probes: tools/rooms_floor_probe.gd, room_nodes_probe.gd, a census of the standing miniatures): not storeys drawn
  too close (the records' display z is in another unit; in the world the alley's storeys stand 3.29 apart at scale 0.714).
  Two rules of a miniature standing on the land were wrong:
  1. Every realised room of such a miniature was the land's (GroundHeight.land_holds(), since "miniature terraces are the
     land's", ae734a47a), a room lifted a storey off the miniature's ground too: the land drew its floor a storey under the
     body and no floor was built at its height. 59 rooms in 40 miniatures (lofts, perches up trees, the kiln's top).
     Now a room lifted more than GroundHeight.LIFT_OFF_LAND (0.25) off its miniature's ground is not held
     (lifted_off_land()): it lays its own floor; the land runs on under it, uncut (land_under_lift(), in land_draws()).
  2. place() stood the miniature on the mean of the land at its footprint's cells, but the bake lays the land flat only
     under its rooms, at their floors as the bake found them (bake/surface_plates.py miniature_terraces()); the cells
     between wander (alley: 55.0 to 71.2). Alley stood 1.56 under the land drawn under its rooms, A Steep Slope 2.69 over
     it; 11 of 111 standing miniatures were off by more than 0.25. Now LayoutLand.settle_on_land() (apply_elevation())
     stands each on the median of the land under its rooms on its ground, where the bake owns it; a later bake reads the
     same floors back, so it stays.
- Test: tests/miniature_lifts_smoke.gd (fast tier, made-up map and land); miniature_ground_smoke checks every lifted room
  lays its own floor (90 on adra) and prints the open rooms still off the land under them (5, single rooms of
  below-the-cliff-wall, log-jam and others: their baked plates are older than the layout; a re-bake lays them).
- Gate on arch: tools/quick_gate.sh miniature_lifts_smoke miniature_ground_smoke local_spaces_synthetic_smoke: PASSED (6 of 6).
- Captures (off screen, arch): ~/mume/storage/tmp/mapedits-1025b/before/ and after/ (m120-*, m121-*, m122-*, m124-*).
- Undo: revert the branch's commit (code only; no overlay entry for 120-122).
- Doubtful, for the user's eye: a lifted room's floor is the ordinary room plate, a flat slab with straight sides over the
  land (the kiln's top, the steep slope's ledges); natural rooms would want wandering edges (follow-up). The user's offer
  to make chunks of the alley an instance was not needed.
- 8173: the Steep Slope now stands on the land under it (104.25, was 106.94 over it), and 8173 lays its own floor.
- The up and down ways: the Pandora import (pandora.json, retired 2026-10-24) gave 9 rooms of the slope one raise of 2.3,
  and MAPEDIT.50 stood every room on storey 0, so each way up was level. data/overlays/layout_hand.json now gives back the
  storeys Pandora had as raises a storey apart (the hand's cap is two storeys, 9.2): 8188-8190 0.0, 8191 8192 8173 4.6,
  8171 8172 8193 9.2 (each entry's note says so; undo: elevation back to 2.3). The placement is untouched. Drawn at the
  slope's scale 0.43: 8173 at 106.22, Hidden Perch 8193 at 108.19 over it, each way a stair rising 1.97 (8186 101.72 up to
  8189 104.25; 8189 up 8192; 8191/8192 up 8171; 8167 up 8172).
- Not done: "up means directly above" -- 8193 stays in its own cell north of 8173 (the user: keep the placement), the way a
  stair between the two.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.

---
id: "MAPEDIT.120"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.120"
owner: "unassigned"
request_id: "f6cb3790325ac018e9fa06ce5671fcc0"
requested_at: "2026-10-25T21:34:41Z"
closed: "2026-12-12"
---

# MAPEDIT.120 — Character sinks below the ground level in this and at least a few rooms to the east

## Request and captured context

```json
{
  "context": {
    "current_room": "7793",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7793"
  },
  "created_at": "2026-10-25T21:34:41Z",
  "description": "Character sinks below the ground level in this and at least a few rooms to the east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/indemma-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f6cb3790325ac018e9fa06ce5671fcc0",
  "rooms": [
    {
      "authored": {
        "centre": [
          414.0,
          -73.0
        ],
        "frame": "space:alley",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          416.0,
          -59.0,
          14.1580610275269
        ]
      },
      "key": "mume:2641061",
      "map_id": "7793",
      "mmapper_cell": [
        414,
        -73,
        0
      ],
      "name": "Overgrown Ruins"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: see Status, round 2026-10-26 (visual acceptance pending: the user).

## Status

Branch mapedit/mrequests-1025 (2026-10-25), stopped early on the coordinator's budget call; before captures in storage/tmp/mrequests-1025/before/ (m110..m124 orbit/eyes views). Nothing applied yet.
- Not diagnosed yet. Facts: space:alley (16 rooms 7793, 7798-7812, MMapper box 414..420 x -73..-70, storeys 0-2) is a
  rule miniature ("displaced", found.json bake.spaces) with a 5x3 footprint at (416..420, -59..-57), front 7760 east, scale
  0.714. Storey-0 rooms stand at z 14.16, storey-2 rooms at 15.59 (the records' display positions): the storeys are only 1.4
  apart, and storey 2 is drawn without a floor. Likely one cause for 120-122 (and MAPEDIT.124): a miniature's upper storey gets
  no floor, and the miniature's base sits under the land of its footprint.
- Next: tools/miniature_surface_probe.gd and tools/instance_storeys_probe.gd on space:alley; the user allows making chunks
  an instance (121).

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
- 7793: the Overgrown Ruins and the alley's ground rooms now stand at 66.69 on the land drawn under them (was 65.13 under
  it); the body stands on the ground (rooms_floor_probe: floor = land).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): reject. got to check, screenshot doesnt show it

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

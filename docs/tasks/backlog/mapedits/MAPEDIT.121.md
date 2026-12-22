---
id: "MAPEDIT.121"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.121"
owner: "unassigned"
request_id: "589e0cabc5bc166d2ae409b1991eb639"
requested_at: "2026-10-25T21:35:25Z"
closed: "2026-11-02"
---

# MAPEDIT.121 — when up here in this room, the floor is not rendered at all. If needed make chunks of this place an 

## Request and captured context

```json
{
  "context": {
    "current_room": "7812",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7812"
  },
  "created_at": "2026-10-25T21:35:25Z",
  "description": "when up here in this room, the floor is not rendered at all. If needed make chunks of this place an instance instead",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "589e0cabc5bc166d2ae409b1991eb639",
  "rooms": [
    {
      "authored": {
        "centre": [
          417.0,
          -71.0
        ],
        "frame": "space:alley",
        "size": [
          1.0,
          1.0
        ],
        "storey": 2
      },
      "display": {
        "frame": "",
        "position": [
          418.0,
          -58.0,
          15.5866327285767
        ]
      },
      "key": "mume:2302529",
      "map_id": "7812",
      "mmapper_cell": [
        418,
        -70,
        0
      ],
      "name": "Rocky Hillock"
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
- 7812: Rocky Hillock (storey 2 of the alley, 6.57 over its ground) lays its own floor at 73.26 (room_nodes_probe:
  surfaced false, a TerrainSurface built); its way down to 7809 reads that floor.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve. Everything i

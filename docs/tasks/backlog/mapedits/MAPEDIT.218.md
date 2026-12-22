---
id: "MAPEDIT.218"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "aed685c49cb6a26bfbebfef55a520ce6"
requested_at: "2026-10-31T13:56:47Z"
closed: "2026-11-15"
---

# MAPEDIT.218 — this exact room may still be world room, it fits both style and spacing, the rooms to the west shoul

## Request and captured context

```json
{
  "context": {
    "current_room": "1020",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1020"
  },
  "created_at": "2026-10-31T13:56:47Z",
  "description": "this exact room may still be world room, it fits both style and spacing, the rooms to the west should be instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "aed685c49cb6a26bfbebfef55a520ce6",
  "rooms": [
    {
      "authored": {
        "centre": [
          69.0,
          -72.0
        ],
        "frame": "space:hidden-tunnel-2",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:hidden-tunnel-2",
        "position": [
          69.0,
          -72.0,
          0.0
        ]
      },
      "key": "mume:7295594",
      "map_id": "1020",
      "mmapper_cell": [
        69,
        -69,
        0
      ],
      "name": "Old Ruins"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_east_lhun.json. Old Ruins 1020 a world room at its cell; the tunnels behind it stay the instance, entered west from 1020. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Review round 1 (the user: a paved floor tile drawn on top of the instance's entrance mound west of 1020): the entrance's footprint was the fit's two cells (68,-68) and (68,-69) (front_fit at 68,-68.5, size 1x2), the mound model standing on the south one and the ground of the footprint (LocalSpaceRoot.build_ground()) paved on the other. Footprint set to the one cell west of 1020 (Portal `at` 68,-69, size 1x1) and `ground` HILLS (the footprint's ground is laid with the outside room's terrain, 1020's paved ruin floor, GroundEdges.ground_terrain()) in tools/place_by_hand/hand_20261031_east_lhun.json; the picture (round2/after2/1020-play.png) shows a flat grass patch where the paving was. Visual acceptance: pending, the user's look.

Review round 2 (the user: "some other strange tile"): it was the flat plate of the entrance's own cell. The entrance now stands inside 1020 against its west side (Portal at 68.625,-69, size 0.25x0.375, as the Mine Entrance does), no cell, no plate; `ground` dropped.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: done

The user's words (tools/accept.py, acc0208b.json):

> perfectly done place, thank you

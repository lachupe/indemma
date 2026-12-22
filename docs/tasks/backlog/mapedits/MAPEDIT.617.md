---
id: "MAPEDIT.617"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5e942894e92138d038cb6bbf32031442"
requested_at: "2026-11-13T19:26:50Z"
closed: "2026-11-14"
---

# MAPEDIT.617 — add this and eastrn room to the instance, this will remove the unnecessary yellow arrow. However ent

## Request and captured context

```json
{
  "context": {
    "current_room": "116673",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116673"
  },
  "created_at": "2026-11-13T19:26:50Z",
  "description": "add this and eastrn room to the instance, this will remove the unnecessary yellow arrow. However entrance (tower) should be placed 1w",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5e942894e92138d038cb6bbf32031442",
  "rooms": [
    {
      "authored": {
        "centre": [
          224.0,
          -29.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          224.0,
          -29.0,
          1.64826762676239
        ]
      },
      "key": "mume:11749541",
      "map_id": "116673",
      "mmapper_cell": [
        224,
        -29,
        0
      ],
      "name": "Twisted Path"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

Twisted Path 116673 and At a Black Tower 116674 are rooms of the small black tower's instance (space:entrance-hall-of-a-small-tower), entered east from Reedy Plains near Fornost 116672 by the hidden blackthorn door, so the arrow to Twisted Path four cells away is gone; the tower stands one cell west, at (224,-28), north of where Twisted Path stood ("to the north reveal snippets of a small, black tower"), its door facing south. Undo: drop the space entry space:entrance-hall-of-a-small-tower from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.

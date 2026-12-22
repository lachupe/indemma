---
id: "MAPEDIT.522"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "408009da1b7ea6b61754ad62629a328d"
requested_at: "2026-11-07T17:52:33Z"
closed: "2026-11-14"
---

# MAPEDIT.522 — the mill is still in the SW corner of the room, and erast is till just a buildinmg

## Request and captured context

```json
{
  "context": {
    "current_room": "120664",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120664"
  },
  "created_at": "2026-11-07T17:52:33Z",
  "description": "the mill is still in the SW corner of the room, and erast is till just a buildinmg",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "408009da1b7ea6b61754ad62629a328d",
  "rooms": [
    {
      "authored": {
        "centre": [
          206.0,
          -94.0
        ],
        "frame": "space:overgrown-cart-path",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:overgrown-cart-path",
        "position": [
          206.0,
          -94.0,
          0.0
        ]
      },
      "key": "mume:2459917",
      "map_id": "120664",
      "mmapper_cell": [
        206,
        -94,
        0
      ],
      "name": "Overgrown Cart Path"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A follow-up 2026-11-07, the windmill prop in the SW corner of Overgrown Cart Path 120664 is suppressed, and Broken Windmill is an instance again with the windmill model in the cell east of the room. Undo: drop the space's display, model, footing, portals lines and the room line. Spec tools/place_by_hand/hand_20261107_greenway.json. Visual acceptance: pending the user's look.

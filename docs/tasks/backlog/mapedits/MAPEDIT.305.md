---
id: "MAPEDIT.305"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ff2e21ba2ee09438296564d8a09f98e4"
requested_at: "2026-10-31T23:48:14Z"
closed: "2026-11-15"
---

# MAPEDIT.305 — this is a legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "3148",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3148"
  },
  "created_at": "2026-10-31T23:48:14Z",
  "description": "this is a legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ff2e21ba2ee09438296564d8a09f98e4",
  "rooms": [
    {
      "authored": {
        "centre": [
          180.0,
          -96.0
        ],
        "frame": "space:living-room-5",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:living-room-5",
        "position": [
          180.0,
          -96.0,
          0.0
        ]
      },
      "key": "mume:11172262",
      "map_id": "3148",
      "mmapper_cell": [
        180,
        -96,
        0
      ],
      "name": "Living Room"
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


## Batch 2026-11-01

Became the legend home `space:living-room-5` (display instance/legendhome, family legend), 9 rooms: 3148 Living Room, 3149 Dining Room, 3150 Kitchen, 3147 Cellar, 3152 Hallway, 3151 Bedroom, 3153 Master Bedroom, 3154 Closet, 3155 Private Vault. Front: 3144 Maggot's Farm, west way, drawn only as a door in that room's side, taking no cell. Barrel's Tunnel 3146 and Under the Barn 3141 (the cellar's way east, which meets the barn off the farmyard) stay with the farm (MAPEDIT.304, group C). Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:living-room-5` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

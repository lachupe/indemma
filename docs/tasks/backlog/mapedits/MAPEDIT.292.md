---
id: "MAPEDIT.292"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0449e2c2a9f3c800de82ae62d0cc69cc"
requested_at: "2026-10-31T23:37:52Z"
closed: "2026-11-15"
---

# MAPEDIT.292 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "113416",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113416"
  },
  "created_at": "2026-10-31T23:37:52Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0449e2c2a9f3c800de82ae62d0cc69cc",
  "rooms": [
    {
      "authored": {
        "centre": [
          171.0,
          -65.0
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
          171.0,
          -65.0,
          0.868716061115265
        ]
      },
      "key": "mume:15687766",
      "map_id": "113416",
      "mmapper_cell": [
        171,
        -65,
        0
      ],
      "name": "The Entrance"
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

Became the legend home `space:the-entrance-dwaling-home` (display instance/legendhome, family legend), 3 rooms: 113416 The Entrance, 113417 Fastolph's Lounge, 119454 Fastolph's Master Bedroom. Front: 108546 Path to Dwaling, west way, drawn only as a door in that room's side, taking no cell. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:the-entrance-dwaling-home` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

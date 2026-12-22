---
id: "MAPEDIT.301"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9ebbbaa30d328b7ed2dfdc0cb68d3d98"
requested_at: "2026-10-31T23:44:54Z"
closed: "2026-11-15"
---

# MAPEDIT.301 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "108367",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108367"
  },
  "created_at": "2026-10-31T23:44:54Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9ebbbaa30d328b7ed2dfdc0cb68d3d98",
  "rooms": [
    {
      "authored": {
        "centre": [
          191.0,
          -72.0
        ],
        "frame": "space:a-perfectly-clean-hobbit-hole",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-perfectly-clean-hobbit-hole",
        "position": [
          191.0,
          -72.0,
          0.0
        ]
      },
      "key": "fp:772f1256c0e8",
      "map_id": "108367",
      "mmapper_cell": [
        191,
        -72,
        0
      ],
      "name": "A Perfectly Clean Hobbit Hole"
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

Became the legend home `space:a-perfectly-clean-hobbit-hole` (display instance/legendhome, family legend), 3 rooms: 108367 A Perfectly Clean Hobbit Hole, 19847 Hillside by the Brandywine, 18074 Torque's Resting Chamber. Front: 108356 Bridgefields, east way, drawn only as a door in that room's side, taking no cell. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:a-perfectly-clean-hobbit-hole` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

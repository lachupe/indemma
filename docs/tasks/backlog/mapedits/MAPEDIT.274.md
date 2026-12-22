---
id: "MAPEDIT.274"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dd2f51e21a6a1ac055cd56ec2eb5c242"
requested_at: "2026-10-31T23:26:00Z"
closed: "2026-11-15"
---

# MAPEDIT.274 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "19817",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "19817"
  },
  "created_at": "2026-10-31T23:26:00Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dd2f51e21a6a1ac055cd56ec2eb5c242",
  "rooms": [
    {
      "authored": {
        "centre": [
          125.0,
          -81.0
        ],
        "frame": "space:the-treehouse-hallway",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-treehouse-hallway",
        "position": [
          125.0,
          -81.0,
          0.0
        ]
      },
      "key": "fp:20e8f711196d",
      "map_id": "19817",
      "mmapper_cell": [
        125,
        -81,
        0
      ],
      "name": "The Treehouse Hallway"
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

Became the legend home `space:the-treehouse-hallway` (display instance/legendhome, family legend), 3 rooms: 19817 The Treehouse Hallway, 19818 The Training Yard, 19819 Gaulgon's Headquarters. Front: 2109 A Small Lonely Hill, up way, drawn only as a door in that room's side, taking no cell. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:the-treehouse-hallway` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

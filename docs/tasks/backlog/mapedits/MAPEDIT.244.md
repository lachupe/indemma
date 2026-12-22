---
id: "MAPEDIT.244"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6ed6984560447c2a0bc7564da2eef4cf"
requested_at: "2026-10-31T22:53:05Z"
closed: "2026-11-15"
---

# MAPEDIT.244 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "119421",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119421"
  },
  "created_at": "2026-10-31T22:53:05Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6ed6984560447c2a0bc7564da2eef4cf",
  "rooms": [
    {
      "authored": {
        "centre": [
          40.0,
          -77.0
        ],
        "frame": "space:elven-village",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          44.0,
          -83.0,
          0.0
        ]
      },
      "key": "fp:bc94434ee766",
      "map_id": "119421",
      "mmapper_cell": [
        40,
        -77,
        0
      ],
      "name": "Kang's Cottage and Archery Range"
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

Became the legend home `space:kang-s-cottage-home` (display instance/legendhome, family legend), 1 room: 119421 Kang's Cottage and Archery Range. Front: 1698 Vegetable Garden, north way, drawn only as a door in that room's side, taking no cell. Taken out of space:elven-village; the house is a door in the side of its village room, no longer a cell of the Grey Havens. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:kang-s-cottage-home` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

---
id: "MAPEDIT.287"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d9088c5842243eb93feeee56486965a7"
requested_at: "2026-10-31T23:32:14Z"
closed: "2026-11-15"
---

# MAPEDIT.287 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "108549",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108549"
  },
  "created_at": "2026-10-31T23:32:14Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d9088c5842243eb93feeee56486965a7",
  "rooms": [
    {
      "authored": {
        "centre": [
          133.0,
          -92.0
        ],
        "frame": "space:blacktoe-s-beautiful-retreat",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:blacktoe-s-beautiful-retreat",
        "position": [
          133.0,
          -92.0,
          0.0
        ]
      },
      "key": "fp:61e4e82f2511",
      "map_id": "108549",
      "mmapper_cell": [
        133,
        -92,
        0
      ],
      "name": "Blacktoe's Beautiful Retreat"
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

Became the legend home `space:blacktoe-s-beautiful-retreat` (display instance/legendhome, family legend), 1 room: 108549 Blacktoe's Beautiful Retreat. Front: 108548 The Path to Sarn Ford, east way, drawn only as a door in that room's side, taking no cell. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:blacktoe-s-beautiful-retreat` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

---
id: "MAPEDIT.295"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7f01ac1937ed177b112280b4f0097340"
requested_at: "2026-10-31T23:40:16Z"
closed: "2026-11-15"
---

# MAPEDIT.295 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "114933",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "114933"
  },
  "created_at": "2026-10-31T23:40:16Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7f01ac1937ed177b112280b4f0097340",
  "rooms": [
    {
      "authored": {
        "centre": [
          184.0,
          -63.0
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
          184.0,
          -63.0,
          1.29245924949646
        ]
      },
      "key": "fp:b20522d82849",
      "map_id": "114933",
      "mmapper_cell": [
        184,
        -63,
        0
      ],
      "name": "Pintsize's Modest Hobbit Home"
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

Became the legend home `space:pintsize-s-modest-hobbit-home-home` (display instance/legendhome, family legend), 1 room: 114933 Pintsize's Modest Hobbit Home. Front: 114930 Path through a Field, west way, drawn only as a door in that room's side, taking no cell. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:pintsize-s-modest-hobbit-home-home` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

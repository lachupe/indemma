---
id: "MAPEDIT.293"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "182b3652bc212483983b64ce8333208f"
requested_at: "2026-10-31T23:38:21Z"
closed: "2026-11-15"
---

# MAPEDIT.293 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "17720",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17720"
  },
  "created_at": "2026-10-31T23:38:21Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "182b3652bc212483983b64ce8333208f",
  "rooms": [
    {
      "authored": {
        "centre": [
          169.0,
          -67.0
        ],
        "frame": "space:the-pine-grove",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-pine-grove",
        "position": [
          169.0,
          -67.0,
          0.0
        ]
      },
      "key": "fp:3efd2a18e394",
      "map_id": "17720",
      "mmapper_cell": [
        169,
        -67,
        0
      ],
      "name": "The Pine Grove"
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

Became the legend home `space:the-pine-grove` (display instance/legendhome, family legend), 3 rooms: 17720 The Pine Grove, 18069 The Underhill's Atrium, 18070 The Guild of Mystics. Front: 2547 Grassy Field, west way, drawn only as a door in that room's side, taking no cell. The rules' miniature space:the-guild-of-mystics is turned down: one home. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:the-pine-grove` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

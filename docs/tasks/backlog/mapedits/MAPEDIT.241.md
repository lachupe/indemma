---
id: "MAPEDIT.241"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c285cc0690f7f088fd88992025c1e9a4"
requested_at: "2026-10-31T22:52:51Z"
closed: "2026-11-15"
---

# MAPEDIT.241 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "108331",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108331"
  },
  "created_at": "2026-10-31T22:52:51Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c285cc0690f7f088fd88992025c1e9a4",
  "rooms": [
    {
      "authored": {
        "centre": [
          42.0,
          -79.0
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
      "key": "fp:ec2f2c05957a",
      "map_id": "108331",
      "mmapper_cell": [
        42,
        -79,
        0
      ],
      "name": "Small but Elegant Home"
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

Became the legend home `space:small-but-elegant-home-home` (display instance/legendhome, family legend), 1 room: 108331 Small but Elegant Home. Front: 108329 An Old Statue, east way, drawn only as a door in that room's side, taking no cell. One of seven homes of the Elven Village (each entered from its own room or side: the Old Statue 108329 has four, south, up, east and west); the rooms are taken out of space:elven-village, so the five houses no longer share the one squeezed cell at 44,-83. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:small-but-elegant-home-home` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

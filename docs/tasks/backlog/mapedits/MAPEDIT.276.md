---
id: "MAPEDIT.276"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bf5441ebe6309a9590897950220e1e0f"
requested_at: "2026-10-31T23:26:24Z"
closed: "2026-11-15"
---

# MAPEDIT.276 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "17531",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17531"
  },
  "created_at": "2026-10-31T23:26:24Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bf5441ebe6309a9590897950220e1e0f",
  "rooms": [
    {
      "authored": {
        "centre": [
          121.0,
          -82.0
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
          121.0,
          -82.0,
          2.38960599899292
        ]
      },
      "key": "fp:0bb1775618a4",
      "map_id": "17531",
      "mmapper_cell": [
        121,
        -82,
        0
      ],
      "name": "Gware's Retreat"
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

Became the legend home `space:gware-s-retreat-home` (display instance/legendhome, family legend), 3 rooms: 17531 Gware's Retreat, 17532 A Cozy Bedroom, 17533 A Horse Corral. Front: 2101 Grassy Hilltop, north way, drawn only as a door in that room's side, taking no cell. The Horse Corral 17533 is a dead end only reached through the retreat, so it is part of the home. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:gware-s-retreat-home` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

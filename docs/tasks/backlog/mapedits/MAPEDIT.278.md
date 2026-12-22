---
id: "MAPEDIT.278"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5f4bdf71060e671b4022a0f4c3360cc3"
requested_at: "2026-10-31T23:26:56Z"
closed: "2026-11-15"
---

# MAPEDIT.278 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "101425",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101425"
  },
  "created_at": "2026-10-31T23:26:56Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5f4bdf71060e671b4022a0f4c3360cc3",
  "rooms": [
    {
      "authored": {
        "centre": [
          127.0,
          -81.0
        ],
        "frame": "space:cavern-entrance",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:cavern-entrance",
        "position": [
          127.0,
          -81.0,
          0.0
        ]
      },
      "key": "fp:47a3e3809c20",
      "map_id": "101425",
      "mmapper_cell": [
        127,
        -81,
        0
      ],
      "name": "Cavern Entrance"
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

Became the legend home `space:cavern-entrance` (display instance/legendhome, family legend), 3 rooms: 101425 Cavern Entrance, 101426 The Stone Foyer, 101427 Kao's Lair. Front: 2125 Prairie, north way, drawn only as a door in that room's side, taking no cell. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:cavern-entrance` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

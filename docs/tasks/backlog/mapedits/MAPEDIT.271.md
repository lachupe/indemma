---
id: "MAPEDIT.271"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b96ccec10fb23aa45f33472705001d1a"
requested_at: "2026-10-31T23:24:02Z"
closed: "2026-11-15"
---

# MAPEDIT.271 — this is a legendhome and should also be lined up according to exits

## Request and captured context

```json
{
  "context": {
    "current_room": "17697",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17697"
  },
  "created_at": "2026-10-31T23:24:02Z",
  "description": "this is a legendhome and should also be lined up according to exits",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b96ccec10fb23aa45f33472705001d1a",
  "rooms": [
    {
      "authored": {
        "centre": [
          113.0,
          -93.0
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
          113.0,
          -93.0,
          2.50339674949646
        ]
      },
      "key": "mume:2128766",
      "map_id": "17697",
      "mmapper_cell": [
        113,
        -93,
        0
      ],
      "name": "Wooden Foyer"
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

Became the legend home `space:wooden-foyer-home` (display instance/legendhome, family legend), 3 rooms: 17697 Wooden Foyer, 101434 Nerak's Study, 101435 A Cozy Loft. Front: 2016 Far Downs, south way, drawn only as a door in that room's side, taking no cell. Lined up according to exits: the home's rooms are laid out in its own frame by the map's exits (Nerak's Study up from the foyer, the loft up again), the foyer's door on the south side of Far Downs 2016. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:wooden-foyer-home` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

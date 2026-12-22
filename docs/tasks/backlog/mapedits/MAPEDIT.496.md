---
id: "MAPEDIT.496"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "de719ab56d124e7431d9e52ef67d584f"
requested_at: "2026-11-07T17:33:16Z"
closed: "2026-11-20"
---

# MAPEDIT.496 — interestingly enough, this small instance MAY be drawn on the actual city. This rooms are the roof t

## Request and captured context

```json
{
  "context": {
    "current_room": "11582",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11582"
  },
  "created_at": "2026-11-07T17:33:16Z",
  "description": "interestingly enough, this small instance MAY be drawn on the actual city. This rooms are the roof tops, of the buildings below them. And the room E U is the one on top of the tower roof. We may place them above the corresponding rooms (may conflict with two rooms above thirstz ranger inn, but this should be solvable.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "de719ab56d124e7431d9e52ef67d584f",
  "rooms": [
    {
      "authored": {
        "centre": [
          216.0,
          -188.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 2
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          216.0,
          -188.0,
          2.0
        ]
      },
      "key": "fp:a54ba3fbf3be",
      "map_id": "11582",
      "mmapper_cell": [
        216,
        -184,
        0
      ],
      "name": "Atop the Roof"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds, no edit: the rooftop rooms are rooms of the city on storeys 2 and 3 over the streets they climb from (tharbad.json MAPEDIT.434/496); this pack moved them once more for MAPEDIT.566 and 567 (hand_20261119_tharbad.json). Undo: drop those lines. Visual acceptance: pending.

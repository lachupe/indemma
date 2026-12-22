---
id: "MAPEDIT.463"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e93f5669e53c760d48df6fe100f1db7b"
requested_at: "2026-11-07T01:44:53Z"
closed: "2026-11-15"
---

# MAPEDIT.463 — this two rooms need to be normal, placed where they belong on the rooftops as it seems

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
  "created_at": "2026-11-07T01:44:53Z",
  "description": "this two rooms need to be normal, placed where they belong on the rooftops as it seems",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e93f5669e53c760d48df6fe100f1db7b",
  "rooms": [
    {
      "authored": {
        "centre": [
          216.0,
          -184.0
        ],
        "frame": "space:the-old-tower-street",
        "size": [
          1.0,
          1.0
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          216.0,
          -189.0,
          0.28571429848671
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): already holds on main fd630057a and f90fba56f (MAPEDIT.434-436, 525): Atop the Roof 11582 and High above the City 11581 are normal rooms of space:tharbad, two storeys over the city's north end over their parents (11584, 11579), no miniature (space:the-old-tower-street is gone). No edit. Undo: drop their lines of tools/place_by_hand/tharbad.json. Visual acceptance: pending.

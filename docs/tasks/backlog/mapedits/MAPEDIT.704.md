---
id: "MAPEDIT.704"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e506c1c774d317ae0245a20362847e41"
requested_at: "2026-11-13T21:47:01Z"
closed: "2026-11-20"
---

# MAPEDIT.704 — where is my "sheer cliff" forming the norther bank?

## Request and captured context

```json
{
  "context": {
    "current_room": "5555",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5555"
  },
  "created_at": "2026-11-13T21:47:01Z",
  "description": "where is my \"sheer cliff\" forming the norther bank?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e506c1c774d317ae0245a20362847e41",
  "rooms": [
    {
      "authored": {
        "centre": [
          320.0,
          -74.0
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
          320.0,
          -74.0,
          0.731565237045288
        ]
      },
      "key": "mume:9078180",
      "map_id": "5555",
      "mmapper_cell": [
        320,
        -74,
        0
      ],
      "name": "The Mitheithel"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The Mitheithel 5555's north side (up to the ruined fortress, "A sheer cliff, forming the northern bank") is a hand cliff side line (data/overlays/sides_hand.json mapedit1119-mitheithel-north-cliff; side_kinds --area=5555 picks it). Undo: delete that line. Unsure: if the bake's drop there is small the cliff may still read low (FIX.499's class). Visual acceptance: pending.

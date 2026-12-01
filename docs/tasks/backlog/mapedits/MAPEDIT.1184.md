---
id: "MAPEDIT.1184"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0daff5fe76306f0069fff8d04c368a05"
requested_at: "2026-11-25T22:32:10Z"
stage: "shots"
branch: "mapedit/land-300-1201"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1184 — the chapel may be well higher and stand in the actual room east.

## Request and captured context

```json
{
  "context": {
    "current_room": "103154",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "103154"
  },
  "created_at": "2026-11-25T22:32:10Z",
  "description": "the chapel may be well higher and stand in the actual room east.",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "0daff5fe76306f0069fff8d04c368a05",
  "rooms": [
    {
      "authored": {
        "centre": [
          324,
          -74
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          324,
          -74,
          1.025390625
        ]
      },
      "key": "mume:4403180",
      "map_id": "103154",
      "mmapper_cell": [
        324,
        -74,
        0
      ],
      "name": "Forest by the Temple Wall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:32:15.414Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): done with MAPEDIT.1187: the temple's front model already stands in the cell east of Forest by the Temple Wall (325,-74, the front Portal mume:4403180 east); summit LH.67 (data/overlays/land_hand.json) raises that cell into one hill with Among the Ruins 5705, 10 high, so the temple stands well higher. Needs a bake.

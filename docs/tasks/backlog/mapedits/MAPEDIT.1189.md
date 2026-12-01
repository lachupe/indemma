---
id: "MAPEDIT.1189"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "73e005dede77972ab2a3b94445a4f725"
requested_at: "2026-11-25T22:39:01Z"
stage: "shots"
branch: "mapedit/ridges-hills-1130@ab28598c4"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1189 — to the west is razor like ridge

## Request and captured context

```json
{
  "context": {
    "current_room": "5932",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5932"
  },
  "created_at": "2026-11-25T22:39:01Z",
  "description": "to the west is razor like ridge",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "73e005dede77972ab2a3b94445a4f725",
  "rooms": [
    {
      "authored": {
        "centre": [
          336,
          -82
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
          336,
          -82,
          1.01689875125885
        ]
      },
      "key": "mume:5826097",
      "map_id": "5932",
      "mmapper_cell": [
        336,
        -82,
        0
      ],
      "name": "East of a Ridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:39:06.776Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-30 (laptop map-edit batch): branch mapedit/ridges-hills-1130@ab28598c4; HS.810: Rugged Hills 5931, the ridge west of East of a Ridge 5932, at least 6 over the road 5873 (baked 8.0; 5932 4.7), its side to 5932 (no way) a face. Undo: drop HS.810. Verify: 5932 eyes looking west, a tall face.  Checks: tools/hand_ids.py check, tests/test_hand_layers.py, test_bake_inputs_contract.py, test_river_under_statements.py, test_cut_off_ways.py, test_specs_apply.py OK. Not baked: the landing bake proves it (heights.json statements held). Visual acceptance: pending.

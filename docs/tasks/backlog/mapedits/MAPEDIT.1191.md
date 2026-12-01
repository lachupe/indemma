---
id: "MAPEDIT.1191"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bb948757a7bdb68e60a5467876b3c45a"
requested_at: "2026-11-25T22:40:34Z"
stage: "shots"
branch: "mapedit/ridges-hills-1130@ab28598c4"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1191 — from here north east, remarkably tall and steep hill - where is it?!

## Request and captured context

```json
{
  "context": {
    "current_room": "5875",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5875"
  },
  "created_at": "2026-11-25T22:40:34Z",
  "description": "from here north east, remarkably tall and steep hill - where is it?!",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "bb948757a7bdb68e60a5467876b3c45a",
  "rooms": [
    {
      "authored": {
        "centre": [
          334,
          -81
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
          334,
          -81,
          1.57438862323761
        ]
      },
      "key": "mume:3591176",
      "map_id": "5875",
      "mmapper_cell": [
        334,
        -81,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:40:39.873Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-30 (laptop map-edit batch): branch mapedit/ridges-hills-1130@ab28598c4; HS.809: Steep Hills 5872, north-east of 5875, at least 7 over the road (baked 10.8, 2.1 over it). Undo: drop HS.809. Verify: 5875 eyes looking north-east.  Checks: tools/hand_ids.py check, tests/test_hand_layers.py, test_bake_inputs_contract.py, test_river_under_statements.py, test_cut_off_ways.py, test_specs_apply.py OK. Not baked: the landing bake proves it (heights.json statements held). Visual acceptance: pending.

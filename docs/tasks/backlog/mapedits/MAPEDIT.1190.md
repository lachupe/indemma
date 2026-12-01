---
id: "MAPEDIT.1190"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f5e652427adb6e5b1fdac42cc7ae1277"
requested_at: "2026-11-25T22:40:01Z"
stage: "shots"
branch: "mapedit/ridges-hills-1130@ab28598c4"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1190 — terrain on both sides is rugged! north and south. I see plains, how comes?

## Request and captured context

```json
{
  "context": {
    "current_room": "5873",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5873"
  },
  "created_at": "2026-11-25T22:40:01Z",
  "description": "terrain on both sides is rugged! north and south. I see plains, how comes?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "f5e652427adb6e5b1fdac42cc7ae1277",
  "rooms": [
    {
      "authored": {
        "centre": [
          335,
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
          335,
          -81,
          1.89622962474823
        ]
      },
      "key": "mume:7819020",
      "map_id": "5873",
      "mmapper_cell": [
        335,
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
    "received_at": "2026-11-25T22:40:06.861Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-30 (laptop map-edit batch): branch mapedit/ridges-hills-1130@ab28598c4; HS.809/HS.810/HS.811: Steep Hills 5872 (north) at least 7 and Rugged Hills 5931 (south) at least 6 over the notch's road 5873, which is level with 5875. Undo: drop the three statements. Verify: 5873 eyes looking north and south, hills on both hands.  Checks: tools/hand_ids.py check, tests/test_hand_layers.py, test_bake_inputs_contract.py, test_river_under_statements.py, test_cut_off_ways.py, test_specs_apply.py OK. Not baked: the landing bake proves it (heights.json statements held). Visual acceptance: pending.

---
id: "MAPEDIT.1195"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "323536977542898914533b1475df666a"
requested_at: "2026-11-25T22:43:12Z"
stage: "shots"
branch: "mapedit/ridges-hills-1130@ab28598c4"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1195 — the char stays mostly at the middle of the cliff, when coming from the south. could be a little bit 

## Request and captured context

```json
{
  "context": {
    "current_room": "5925",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5925"
  },
  "created_at": "2026-11-25T22:43:12Z",
  "description": "the char stays mostly at the middle of the cliff, when coming from the south. could be a little bit more north",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "323536977542898914533b1475df666a",
  "rooms": [
    {
      "authored": {
        "centre": [
          341,
          -76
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
          341,
          -76,
          2.8736412525177
        ]
      },
      "key": "mume:14149295",
      "map_id": "5925",
      "mmapper_cell": [
        341,
        -76,
        0
      ],
      "name": "On a Rocky Hilltop"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:43:17.592Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-30 (laptop map-edit batch): branch mapedit/ridges-hills-1130@ab28598c4; spec tools/place_by_hand/mapedit_1130_ridges.json applied (no --force needed): On a Rocky Hilltop 5925 at (341,-75.75) size 1x0.5, Secluded Valley 5926 at (341,-76.75) size 1x1.5 so their ways still meet; space_dump --all --against: only 5925 and 5926 differ; room_fingerprint --around=5925 --reach=2 --against: 12 neighbours' ground/exit meta, all within reach 2. Undo: drop the spec's two lines. Verify: walk in from 5926, the character on the top.  Checks: tools/hand_ids.py check, tests/test_hand_layers.py, test_bake_inputs_contract.py, test_river_under_statements.py, test_cut_off_ways.py, test_specs_apply.py OK. Not baked: the landing bake proves it (heights.json statements held). Visual acceptance: pending.

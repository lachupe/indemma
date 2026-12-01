---
id: "MAPEDIT.1193"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9c1350cdb7cb663b528298e13640016f"
requested_at: "2026-11-25T22:42:10Z"
stage: "shots"
branch: "mapedit/ridges-hills-1130@ab28598c4"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1193 — the exit east might be a bit more accessable

## Request and captured context

```json
{
  "context": {
    "current_room": "5870",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5870"
  },
  "created_at": "2026-11-25T22:42:10Z",
  "description": "the exit east might be a bit more accessable",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "9c1350cdb7cb663b528298e13640016f",
  "rooms": [
    {
      "authored": {
        "centre": [
          336,
          -80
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
          -80,
          -0.58232843875885
        ]
      },
      "key": "mume:5046406",
      "map_id": "5870",
      "mmapper_cell": [
        336,
        -80,
        0
      ],
      "name": "Narrow Canyon"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:42:15.957Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-30 (laptop map-edit batch): branch mapedit/ridges-hills-1130@ab28598c4; HS.812: Narrow Canyon 5870 at 2.0 (baked -2.7), so its way east to Rocky Hills 5902 (8.55) climbs about 6.5, not 11.2; still 9.3 over 5869. Undo: drop HS.812. Verify: 5870 eyes looking east.  Checks: tools/hand_ids.py check, tests/test_hand_layers.py, test_bake_inputs_contract.py, test_river_under_statements.py, test_cut_off_ways.py, test_specs_apply.py OK. Not baked: the landing bake proves it (heights.json statements held). Visual acceptance: pending.

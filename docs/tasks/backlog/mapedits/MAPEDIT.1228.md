---
id: "MAPEDIT.1228"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "586f5ab6c230d5ba58d05ed458f9ff4b"
requested_at: "2026-11-25T23:47:41Z"
stage: "shots"
branch: "mapedit/batch3-1130@893c32aa8"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1228 — steep and rocky slope

## Request and captured context

```json
{
  "context": {
    "current_room": "7203",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7203"
  },
  "created_at": "2026-11-25T23:47:41Z",
  "description": "steep and rocky slope",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "586f5ab6c230d5ba58d05ed458f9ff4b",
  "rooms": [
    {
      "authored": {
        "centre": [
          411,
          -75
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
          411,
          -75,
          6.75101900100708
        ]
      },
      "key": "mume:10097603",
      "map_id": "7203",
      "mmapper_cell": [
        411,
        -75,
        0
      ],
      "name": "Rocky Slope"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:47:46.948Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-30 (laptop map-edit batch, the Trollshaws and the Ettenmoors rim): branch mapedit/batch3-1130@893c32aa8; HS.817 Rocky Plateau 7205 at least 1.5 over Rocky Slope 7203 (baked 32.0 against 31.1), HS.818 7203 at least 1.5 over Light Forest 7200 (holds today, 31.1 against 28.9): the slope climbs west to the plateau and falls east to the forest (with HS.813/814 lifting the plateau the climb steepens). Undo: drop HS.817, HS.818 and bake again. Verify: 7203 reads as a slope up to the plateau west. Checks: tools/hand_ids.py check (no duplicates), tests test_hand_layers, test_side_kinds, test_readings_sides, test_bake_inputs_contract, test_specs_apply OK. No room moved (no spec, heights and a side line only), so no space_dump proof. Not baked: the landing bake proves it (heights.json `statements` held, `unmet` empty round these rooms). Visual acceptance: pending.

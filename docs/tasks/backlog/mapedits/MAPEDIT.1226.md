---
id: "MAPEDIT.1226"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "23eca53bfe246e3b48cf0388c59631fd"
requested_at: "2026-11-25T23:46:49Z"
stage: "shots"
branch: "mapedit/batch3-1130@893c32aa8"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1226 — surrounding you on the northernm southern eastern are HIGH cliffs. Where?

## Request and captured context

```json
{
  "context": {
    "current_room": "7211",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7211"
  },
  "created_at": "2026-11-25T23:46:49Z",
  "description": "surrounding you on the northernm southern eastern are HIGH cliffs. Where?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "23eca53bfe246e3b48cf0388c59631fd",
  "rooms": [
    {
      "authored": {
        "centre": [
          410,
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
          410,
          -76,
          7.57472848892212
        ]
      },
      "key": "mume:11227305",
      "map_id": "7211",
      "mmapper_cell": [
        410,
        -76,
        0
      ],
      "name": "Under the High Cliffs"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:46:54.764Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-30 (laptop map-edit batch, the Trollshaws and the Ettenmoors rim): branch mapedit/batch3-1130@893c32aa8; HS.813 (7205 over 7211 by 4.6, north), HS.815 (Light Woods 7202 over 7211 by 3.0, east), HS.816 (High Hills 7249 over 7211 by 4.6, south; holds today): Under the High Cliffs 7211 a foot with faces on its north, east and south, its only way west up into the High Hills 7210. Undo: drop HS.813, HS.815, HS.816 and bake again. Verify: in 7211, cliffs rise north, east and south. Decided by the laptop batch, 2026-11-30: east 3.0, the others a storey. Checks: tools/hand_ids.py check (no duplicates), tests test_hand_layers, test_side_kinds, test_readings_sides, test_bake_inputs_contract, test_specs_apply OK. No room moved (no spec, heights and a side line only), so no space_dump proof. Not baked: the landing bake proves it (heights.json `statements` held, `unmet` empty round these rooms). Visual acceptance: pending.

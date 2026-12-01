---
id: "MAPEDIT.1208"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "24c03a37c7efd8e5a036282f74d9cb83"
requested_at: "2026-11-25T23:08:52Z"
stage: "shots"
branch: "mapedit/batch3-1130@893c32aa8"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1208 — west should be blocked. And there is some sort of ravine, which is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "6600",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6600"
  },
  "created_at": "2026-11-25T23:08:52Z",
  "description": "west should be blocked. And there is some sort of ravine, which is missing",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "24c03a37c7efd8e5a036282f74d9cb83",
  "rooms": [
    {
      "authored": {
        "centre": [
          364,
          -67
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
          364,
          -67,
          3.22265625
        ]
      },
      "key": "mume:3760165",
      "map_id": "6600",
      "mmapper_cell": [
        364,
        -67,
        0
      ],
      "name": "Dark Ravine"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:08:57.940Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-30 (laptop map-edit batch, the Trollshaws and the Ettenmoors rim): branch mapedit/batch3-1130@893c32aa8; HS.819 Hillocks 6601 at least 3.0 over the Dark Ravine 6600 (baked 12.7 against 14.8, the ravine stood as a bump), and side line mapedit-1208-dark-ravine-west (data/overlays/sides_hand.json, kind cliff, 6600 west; the table drew a bank with a drop of 2.5). Undo: drop HS.819 and the side line, bake again. Verify: the ravine sits under its west wall, no way west. Left: the ravine's long shape southwest to Forested Vale 6606 (its down way) is the land-shape track's. Checks: tools/hand_ids.py check (no duplicates), tests test_hand_layers, test_side_kinds, test_readings_sides, test_bake_inputs_contract, test_specs_apply OK. No room moved (no spec, heights and a side line only), so no space_dump proof. Not baked: the landing bake proves it (heights.json `statements` held, `unmet` empty round these rooms). Visual acceptance: pending.

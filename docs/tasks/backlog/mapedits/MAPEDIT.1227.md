---
id: "MAPEDIT.1227"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5d8f58dbca96e48d4bbbbbe15750a9cd"
requested_at: "2026-11-25T23:47:21Z"
stage: "shots"
branch: "mapedit/batch3-1130@893c32aa8"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1227 — plateau on the huge cliff...

## Request and captured context

```json
{
  "context": {
    "current_room": "7205",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "7205"
  },
  "created_at": "2026-11-25T23:47:21Z",
  "description": "plateau on the huge cliff...",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "5d8f58dbca96e48d4bbbbbe15750a9cd",
  "rooms": [
    {
      "authored": {
        "centre": [
          410,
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
          410,
          -75,
          6.95142650604248
        ]
      },
      "key": "mume:6015493",
      "map_id": "7205",
      "mmapper_cell": [
        410,
        -75,
        0
      ],
      "name": "Rocky Plateau"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:47:27.165Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-30 (laptop map-edit batch, the Trollshaws and the Ettenmoors rim): branch mapedit/batch3-1130@893c32aa8; HS.813 Rocky Plateau 7205 at least 4.6 over Under the High Cliffs 7211 (baked 32.0 against 34.8), HS.814 7205 at least 2.4 over Tall Woods 7209 (baked 32.0 against 37.8): the plateau on its south and west cliffs, as its words say. Undo: drop HS.813, HS.814 and bake again. Verify: from 7211 the plateau stands as a cliff above to the north; from 7209 it rises east. Decided by the laptop batch, 2026-11-30: 4.6 (a storey) and 2.4 (a step); the solve tilts the plateau's ways (7204, 7203) with it. Checks: tools/hand_ids.py check (no duplicates), tests test_hand_layers, test_side_kinds, test_readings_sides, test_bake_inputs_contract, test_specs_apply OK. No room moved (no spec, heights and a side line only), so no space_dump proof. Not baked: the landing bake proves it (heights.json `statements` held, `unmet` empty round these rooms). Visual acceptance: pending.

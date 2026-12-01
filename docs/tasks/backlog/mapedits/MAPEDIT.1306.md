---
id: "MAPEDIT.1306"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "86008390b80b70117c7e4b6a2d942290"
requested_at: "2026-11-28T11:52:28Z"
stage: "shots"
branch: "mapedit/crack-valley-1128"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1306 — move this room 1west

## Request and captured context

```json
{
  "context": {
    "current_room": "8550",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8550"
  },
  "created_at": "2026-11-28T11:52:28Z",
  "description": "move this room 1west",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "86008390b80b70117c7e4b6a2d942290",
  "rooms": [
    {
      "authored": {
        "centre": [
          454,
          -45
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
          454,
          -45,
          18.675271987915
        ]
      },
      "key": "mume:8111316",
      "map_id": "8550",
      "mmapper_cell": [
        454,
        -45,
        0
      ],
      "name": "On a Cliff"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:52:36.099Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-28)

Branch mapedit/crack-valley-1128, spec tools/place_by_hand/mapedit_1128_crack_valley.json (one spec for MAPEDIT.1303-1312). No bake: shows after the coordinator's landing bake. Not made: MAPEDIT.1308 says this move west was wrong; 8550 moved one south instead.

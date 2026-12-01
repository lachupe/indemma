---
id: "MAPEDIT.1017"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8ca5d2700441b1a46e1476aff0eda946"
requested_at: "2026-11-18T23:43:28Z"
stage: "shots"
branch: "mapedit/pack-1119"
stage_note: "likely-fixed sweep 2026-11-27 (low): hand spec on main: mapedit173_ridge_hut.json; BUT stage_note: acceptance 2026-11-20: broken, see the record"
---

# MAPEDIT.1017 — place the entrance in the actual room 1n, not here

## Request and captured context

```json
{
  "context": {
    "current_room": "8896",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8896"
  },
  "created_at": "2026-11-18T23:43:28Z",
  "description": "place the entrance in the actual room 1n, not here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8ca5d2700441b1a46e1476aff0eda946",
  "rooms": [
    {
      "authored": {
        "centre": [
          491,
          -72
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
          491,
          -72,
          2.2291100025177
        ]
      },
      "key": "mume:6773474",
      "map_id": "8896",
      "mmapper_cell": [
        491,
        -72,
        0
      ],
      "name": "A Ridge in the Fields"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:43:34.113Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the Small Village's one way in from A Ridge in the Fields 8896 is a village icon (0.8 a side) in the free cell north of the ridge (491,-71), facing south, not a house in the middle of the ridge; space:inside-a-small-village icon village. Spec tools/place_by_hand/mapedit173_ridge_hut.json (extended). Undo: put the portal at [491,-72] size 0.25 and icon house back, apply again. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> I mean, it finally looks good, but we need a proper icon

Capture rooms: 8896, 1017

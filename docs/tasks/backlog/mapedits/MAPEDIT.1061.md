---
id: "MAPEDIT.1061"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "23b294e420ada938715e770676ea666e"
requested_at: "2026-11-19T00:33:32Z"
stage: "shots"
branch: "mapedit/pack-1119"
stage_note: "likely-fixed sweep 2026-11-27 (low): hand spec on main: mapedit_1119_mirkwood_tangle.json; BUT stage_note: acceptance 2026-11-20: broken, see the r"
---

# MAPEDIT.1061 — also an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "106813",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106813"
  },
  "created_at": "2026-11-19T00:33:32Z",
  "description": "also an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "23b294e420ada938715e770676ea666e",
  "rooms": [
    {
      "authored": {
        "centre": [
          552,
          -83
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
          552,
          -83,
          1.65591037273407
        ]
      },
      "key": "mume:13762826",
      "map_id": "106813",
      "mmapper_cell": [
        552,
        -83,
        0
      ],
      "name": "Deep in the Tangle"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:33:38.092Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Deep in the Tangle 106813, reached only by the hidden door north of Abundant Undergrowth 106793, is a one-room instance (space:deep-in-the-tangle). Spec mapedit_1119_mirkwood_tangle.json. Undo: drop the deep-in-the-tangle line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> or may be squeze into parent room?

Capture rooms: 106813, 1061

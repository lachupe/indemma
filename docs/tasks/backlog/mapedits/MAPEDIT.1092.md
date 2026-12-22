---
id: "MAPEDIT.1092"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b904eb203797ecc30305d4de2339707d"
requested_at: "2026-11-19T01:26:44Z"
closed: "2026-11-20"
---

# MAPEDIT.1092 — up until this room

## Request and captured context

```json
{
  "context": {
    "current_room": "111838",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111838"
  },
  "created_at": "2026-11-19T01:26:44Z",
  "description": "up until this room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b904eb203797ecc30305d4de2339707d",
  "rooms": [
    {
      "authored": {
        "centre": [
          584,
          -57
        ],
        "frame": "space:blackened-outpost",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:blackened-outpost",
        "position": [
          584,
          -57,
          0
        ]
      },
      "key": "mume:3221776",
      "map_id": "111838",
      "mmapper_cell": [
        584,
        -57,
        0
      ],
      "name": "Damp Cave"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:26:50.127Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Done with MAPEDIT.1091: the caves' instance reaches up to Damp Cave 111838 (and the dead end north of it). Spec hand_20261119_emyn_nu_fuin.json. Undo: drop the roughly-hewn-tunnel line. Visual acceptance: pending.

---
id: "MAPEDIT.1091"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1d8a43518030d9cc50b64bc2ee2266e1"
requested_at: "2026-11-19T01:26:23Z"
closed: "2026-11-20"
---

# MAPEDIT.1091 — this room and further E and S - instance

## Request and captured context

```json
{
  "context": {
    "current_room": "111725",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111725"
  },
  "created_at": "2026-11-19T01:26:23Z",
  "description": "this room and further E and S - instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1d8a43518030d9cc50b64bc2ee2266e1",
  "rooms": [
    {
      "authored": {
        "centre": [
          583,
          -61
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
          583,
          -61,
          0
        ]
      },
      "key": "mume:16586302",
      "map_id": "111725",
      "mmapper_cell": [
        583,
        -61,
        0
      ],
      "name": "Well-Stocked Armoury"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:26:28.569Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Read: inside the Blackened Outpost instance, the orcs' caves are an instance of their own (space:roughly-hewn-tunnel, 13 rooms): Well-Stocked Armoury 111725 and the rooms east and south of it, the Roughly-hewn Tunnel, Gruesome Cavern, Damp Cave 111838 and Collapsed Dead-end 111839. It is entered south from Blackened Outpost 111713 (the armoury) and north from it (Damp Cave's door). Spec hand_20261119_emyn_nu_fuin.json. Undo: drop the roughly-hewn-tunnel line. Visual acceptance: pending.

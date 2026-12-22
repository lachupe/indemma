---
id: "MAPEDIT.1083"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "46fc6115f2f6a944b80a2f4624143170"
requested_at: "2026-11-19T01:15:57Z"
closed: "2026-11-20"
---

# MAPEDIT.1083 — this, 1s, 1sw, 1se as instance

## Request and captured context

```json
{
  "context": {
    "current_room": "111790",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111790"
  },
  "created_at": "2026-11-19T01:15:57Z",
  "description": "this, 1s, 1sw, 1se as instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "46fc6115f2f6a944b80a2f4624143170",
  "rooms": [
    {
      "authored": {
        "centre": [
          580,
          -84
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
          580,
          -84,
          2.17900824546814
        ]
      },
      "key": "mume:2520577",
      "map_id": "111790",
      "mmapper_cell": [
        580,
        -84,
        0
      ],
      "name": "Underground Channel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:16:02.517Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Underground Channel 111790, 1s Fork in a Channel 111789, 1sw 111788 and 1se 111791 are one instance (space:underground-channel, icon cave), entered south from Steep Slope above the Old Forest Road 111792 (and down from 111785, 111793 and the fell forest). Spec hand_20261119_mirkwood_east.json. Undo: drop the underground-channel line. Visual acceptance: pending.

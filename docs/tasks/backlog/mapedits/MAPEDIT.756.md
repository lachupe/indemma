---
id: "MAPEDIT.756"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ffc5fc088ee0206bd73c6126df51d3b8"
requested_at: "2026-11-14T16:59:54Z"
closed: "2026-11-20"
---

# MAPEDIT.756 — the terrain going west should be on the same height and same smoothness as the rooms W and 2W

## Request and captured context

```json
{
  "context": {
    "current_room": "17760",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17760"
  },
  "created_at": "2026-11-14T16:59:54Z",
  "description": "the terrain going west should be on the same height and same smoothness as the rooms W and 2W",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ffc5fc088ee0206bd73c6126df51d3b8",
  "rooms": [
    {
      "authored": {
        "centre": [
          249,
          -65.75
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          249,
          -66,
          2.03804349899292
        ]
      },
      "key": "mume:6946597",
      "map_id": "17760",
      "mmapper_cell": [
        252,
        -63,
        0
      ],
      "name": "Before an Abandoned Tower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T17:00:00.215Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/heights_hand.json HS.681 (share): Before an Abandoned Tower 17760 and the Hilltop Plateau rooms 17761, 17762 on one level. Undo: drop HS.681. Visual acceptance: pending.

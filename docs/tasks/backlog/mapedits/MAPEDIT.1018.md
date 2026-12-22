---
id: "MAPEDIT.1018"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "518612d7feaa5ff3f8f0f7c1026af27c"
requested_at: "2026-11-18T23:45:35Z"
closed: "2026-11-20"
---

# MAPEDIT.1018 — do an override. This is a dynamic changing places. Sometimes it is intact, sometimes it is razed. Ne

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
  "created_at": "2026-11-18T23:45:35Z",
  "description": "do an override. This is a dynamic changing places. Sometimes it is intact, sometimes it is razed. Never both. SO, just keep the normal one north. and the second one - just hide the entrance. Game will sort it out. We need one village to the north, thats it",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "518612d7feaa5ff3f8f0f7c1026af27c",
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
    "received_at": "2026-11-18T23:45:41.193Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the razed state space:a-burnt-down-house draws nothing (look none, as since MAPEDIT.82) and its portal now sits on the intact village's spot north of the ridge, so only the one village mark shows; MUME decides which state the door leads into. Spec tools/place_by_hand/mapedit173_ridge_hut.json. Undo: put its at [491,-72] back. If a second mark still shows after the bake, a rule draws it: needs code. Visual acceptance: pending.

---
id: "MAPEDIT.958"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ad774da4d6918f509c1d7434c78f4add"
requested_at: "2026-11-17T21:32:18Z"
closed: "2026-11-20"
---

# MAPEDIT.958 — this really is high room. It's even caleed highland boulders! exit exits D N which leads north, whic

## Request and captured context

```json
{
  "context": {
    "current_room": "98193",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "98193"
  },
  "created_at": "2026-11-17T21:32:18Z",
  "description": "this really is high room. It's even caleed highland boulders! exit exits D N which leads north, which means this room is higher then the north. Wtf",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ad774da4d6918f509c1d7434c78f4add",
  "rooms": [
    {
      "authored": {
        "centre": [
          459,
          -168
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
          459,
          -168,
          2.44735050201416
        ]
      },
      "key": "mume:3280890",
      "map_id": "98193",
      "mmapper_cell": [
        459,
        -168,
        0
      ],
      "name": "Highland Boulders"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T21:32:28.091Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/heights_hand.json HS.680: Highland Boulders 98193 at least 1.5 over Rocky Depression 98212 north of it (its way north a climb down off the small cliff). Shows after the bake. Undo: drop HS.680. Visual acceptance: pending.

---
id: "MAPEDIT.777"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "59f6047d4de34ba3bcebb9755ef9cb7e"
requested_at: "2026-11-14T23:44:14Z"
closed: "2026-11-20"
---

# MAPEDIT.777 — north should be a wall

## Request and captured context

```json
{
  "context": {
    "current_room": "96845",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "96845"
  },
  "created_at": "2026-11-14T23:44:14Z",
  "description": "north should be a wall",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "59f6047d4de34ba3bcebb9755ef9cb7e",
  "rooms": [
    {
      "authored": {
        "centre": [
          392,
          -26
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          392,
          -26,
          -2
        ]
      },
      "key": "mume:1647928",
      "map_id": "96845",
      "mmapper_cell": [
        392,
        -24,
        0
      ],
      "name": "Warrior Training Yard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:44:19.323Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Left 2026-11-19 (pack-1119): needs code: Warrior Training Yard 96845's north side has a door (to A Small Wooden Building 96846), so no closed-side line applies; drawing a door side as a building wall with its door is FEAT.97's class (an exit's doorway in a wall).

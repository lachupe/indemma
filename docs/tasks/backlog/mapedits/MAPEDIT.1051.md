---
id: "MAPEDIT.1051"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0cb65ef7f70ea1d997d1b68ba1e716c8"
requested_at: "2026-11-19T00:14:36Z"
closed: "2026-11-20"
---

# MAPEDIT.1051 — actually also a tunnel, place this tunnel like cave icon between the rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "108895",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108895"
  },
  "created_at": "2026-11-19T00:14:36Z",
  "description": "actually also a tunnel, place this tunnel like cave icon between the rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0cb65ef7f70ea1d997d1b68ba1e716c8",
  "rooms": [
    {
      "authored": {
        "centre": [
          519,
          -80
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
          519,
          -80,
          2.98743200302124
        ]
      },
      "key": "mume:15709631",
      "map_id": "108895",
      "mmapper_cell": [
        521,
        -74,
        0
      ],
      "name": "A Tunnel under the Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:14:42.083Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): No change: A Tunnel under the Forest 108895 already stands in the cell between A Ravaged Forest 106628 (west) and Dreary Forest 106433 (east) (MAPEDIT.63's line).

Left 2026-11-19: needs a model and a hand-layer edit: a tunnel-like cave icon between the rooms needs MAPEDIT.1052's instance, and that is blocked. See MAPEDIT.1052. Visual acceptance: pending.

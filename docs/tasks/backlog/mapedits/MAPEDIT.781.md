---
id: "MAPEDIT.781"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "80bf7694c359bd2f0962941b1233100b"
requested_at: "2026-11-14T23:48:08Z"
closed: "2026-11-17"
---

# MAPEDIT.781 — squeeze this room with 8039

## Request and captured context

```json
{
  "context": {
    "current_room": "8042",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8042"
  },
  "created_at": "2026-11-14T23:48:08Z",
  "description": "squeeze this room with 8039",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "80bf7694c359bd2f0962941b1233100b",
  "rooms": [
    {
      "authored": {
        "centre": [
          393,
          -27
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
          393,
          -27,
          -2
        ]
      },
      "key": "mume:15727070",
      "map_id": "8042",
      "mmapper_cell": [
        393,
        -25,
        0
      ],
      "name": "The Rivendell Stables"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:48:14.065Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): Superseded by MAPEDIT.783 ("nevermind previous ticket about this room"): the Stables are squeezed into A Large Field 1w, not with the Herbalist.
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell). Visual acceptance: pending.

---
id: "MAPEDIT.1164"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bbc2fb86f975da4dc8210859cf813327"
requested_at: "2026-11-23T00:18:41Z"
closed: "2026-11-28"
---

# MAPEDIT.1164 — make this swamp an instance. like this block of rooms on the mmapper map

## Request and captured context

```json
{
  "context": {
    "current_room": "112352",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112352"
  },
  "created_at": "2026-11-23T00:18:41Z",
  "description": "make this swamp an instance. like this block of rooms on the mmapper map",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bbc2fb86f975da4dc8210859cf813327",
  "rooms": [
    {
      "authored": {
        "centre": [
          599,
          -53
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
          599,
          -53,
          2.02106523513794
        ]
      },
      "key": "fp:f6884bf419f4",
      "map_id": "112352",
      "mmapper_cell": [
        599,
        -53,
        0
      ],
      "name": "Foul Sunless Bog"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-23T00:18:46.663Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: A. Emyn-nu-Fuin land and layout (route: the Emyn session, on top of MAPEDIT.1148)
Note: layout: the swamp becomes an instance

## Outcome (2026-11-23)

Branch mapedit/emyn-swamp, same spec: space:emyn-foul-swamp, an 11-room instance entered by 112095 down, leaving one-way west to 112138. Undo: drop the space line.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already an instance on main (space:emyn-foul-swamp, hand_20261123_emyn_swamp.json). Not staged.

Capture rooms: 112352 112095

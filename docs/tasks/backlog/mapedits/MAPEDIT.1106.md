---
id: "MAPEDIT.1106"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5be6796ff044abd1f5cdc80ccdfe4967"
requested_at: "2026-11-20T00:01:50Z"
covered_by: "FIX.798"
superseded_by: "MAPEDIT.1338"
closed: "2026-12-21"
---

# MAPEDIT.1106 — to previous ticket. landing to this room, It should be lifted a bit, water removed and bdige got to 

## Request and captured context

```json
{
  "context": {
    "current_room": "11897",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11897"
  },
  "created_at": "2026-11-20T00:01:50Z",
  "description": "to previous ticket. landing to this room, It should be lifted a bit, water removed and bdige got to lead to it.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5be6796ff044abd1f5cdc80ccdfe4967",
  "rooms": [
    {
      "authored": {
        "centre": [
          254,
          -167.75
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
          254,
          -168,
          0.224608704447746
        ]
      },
      "key": "mume:6671087",
      "map_id": "11897",
      "mmapper_cell": [
        254,
        -168,
        0
      ],
      "name": "Before a Wooden Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:01:59.880Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Changed: HS.822 (data/overlays/heights_hand.json): 11897 level with the west bank 11923 (2.25; was 1.05), so it is lifted and the bridge 11924 leads onto it. Water: 11897's marshiness is 0 (dry by its words), so once raised over the Glanduin Delta 99327 (the cell's south half, -0.35) no water should stand on it; unverified until the bake. Needs a bake.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still not done, files another ticket too

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-21 by MAPEDIT.1338

One bank: the bridge 11924 landing at 11897. Audit 2026-12-21, reviewed by Fable.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1347 (Rooms whose words say dry land or a dry bed are still laid as water, and a bridge gets no bank there).

One part belongs to FIX.798; see its note of 2026-12-21.

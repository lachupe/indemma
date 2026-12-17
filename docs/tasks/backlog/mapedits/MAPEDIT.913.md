---
id: "MAPEDIT.913"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cb73a151bc166e6f53503e1693b61c6b"
requested_at: "2026-11-17T14:02:43Z"
landed: "eaf99d000b17 2026-12-10"
asked_user: "2026-12-16 eaf99d000b17 2992bc3e7461a8cf the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.913 — the ground here is flickering a lot. Seems like 2 ground plus piers drawn below the pier and on the 

## Request and captured context

```json
{
  "context": {
    "current_room": "1618",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1618"
  },
  "created_at": "2026-11-17T14:02:43Z",
  "description": "the ground here is flickering a lot. Seems like 2 ground plus piers drawn below the pier and on the ground",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cb73a151bc166e6f53503e1693b61c6b",
  "rooms": [
    {
      "authored": {
        "centre": [
          45,
          -81
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          45,
          -81,
          0
        ]
      },
      "key": "mume:14514991",
      "map_id": "1618",
      "mmapper_cell": [
        45,
        -81,
        0
      ],
      "name": "Fishing Pier"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:02:49.107Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Pictures through the capture console, 2026-11-25 (parked: features first, the user's order)

On main 65894aa35, off screen on the GPU (storage/tmp/ground-flicker-1 to -4). Not reproduced in still frames:
- At rest, five shots of an unchanged play view (orbit 46, pitch 0.7) of 1618 (MAPEDIT.913) and 108329 (MAPEDIT.916) differ
  only in water foam, wind in the foliage and the hedge's see-through fade: no ground pixel changes from frame to frame.
- The land is not the second ground there: `#hide land` changes only foam and shadow edges, at rest and along walks (1618 to
  1617 and 1619, 108329 to 1698, 1699 and 1621, at a quarter, half and three quarters of each step; at most 2410 pixels, none
  on a floor). Hiding the local spaces does not change the floors either.
- 1618's floor is one plate (Ground/TerrainSurface at height 0) under the pier's props; 108329 (a third-size room of the
  elven village drawn in the Grey Havens' frame) has its plate at 0 beside 1698's and 1699's, all at 0. The green beside
  the statue is a raised flat plate inside the hedge's enclosure, not a mix with the paving in a still.
Left: a flicker needs the camera moving (the user's own look) or a pair the stills cannot show. Next: run
tools/flicker_census.gd (branch fix/flicker-class, FIX.620) on 1618, 108329, 1698 and 1699, and look live while turning the
camera; the pier's dark slab under the water at its east edge is worth a look (913: "piers drawn below the pier").

Duplicate filed later: MAPEDIT.1248 ("flicker BELOW the pier", same room), superseded into this record 2026-12-01.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

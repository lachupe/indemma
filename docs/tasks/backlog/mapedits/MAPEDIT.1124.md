---
id: "MAPEDIT.1124"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6e0deaa87d9a998446d823572d1508b5"
requested_at: "2026-11-20T00:33:21Z"
closed: "2026-12-12"
---

# MAPEDIT.1124 — we actually fixed this models didn't we - i mean the boulder in this room, it has a sort of place un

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
  "created_at": "2026-11-20T00:33:21Z",
  "description": "we actually fixed this models didn't we - i mean the boulder in this room, it has a sort of place underneath it",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6e0deaa87d9a998446d823572d1508b5",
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
          2.65285325050354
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
    "received_at": "2026-11-20T00:33:29.337Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: the boulder's "place underneath" is the rock plinth the game adds under a piece the bake did not seat, block B3 (FIX.538, remove the rock plinth under way-in pieces); no hand line here.

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 98193 "Highland Boulders" (the Lorien Surroundings, FIELD, data/map/rooms/098.txt): a boulder-covered cliff with a crevice; down to 98194 Smelly Chamber, north climb to 98212.
- Worker note 2026-12-01 (this ticket) identified it: the plinth of ModelFooting.seat(); FIX.538 (open) removes it by seating every piece in the bake.
- Reply: the model was fixed, the pad under it is that plinth and is going away; whether it is wanted: no, per FIX.538 (the user's own words there).
- Not confirmed in a picture by me.

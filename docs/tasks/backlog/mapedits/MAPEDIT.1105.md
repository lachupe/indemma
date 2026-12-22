---
id: "MAPEDIT.1105"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "377296a27771b276bb7f638bdeea11e3"
requested_at: "2026-11-20T00:01:21Z"
covered_by: "FIX.798"
superseded_by: "MAPEDIT.1338"
closed: "2026-12-21"
---

# MAPEDIT.1105 — the bridge needs some landing into the room it goes in. Right now it just hangs there

## Request and captured context

```json
{
  "context": {
    "current_room": "11924",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11924"
  },
  "created_at": "2026-11-20T00:01:21Z",
  "description": "the bridge needs some landing into the room it goes in. Right now it just hangs there",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "377296a27771b276bb7f638bdeea11e3",
  "rooms": [
    {
      "authored": {
        "centre": [
          253,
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
          253,
          -168,
          0.574478268623352
        ]
      },
      "key": "mume:12417593",
      "map_id": "11924",
      "mmapper_cell": [
        253,
        -168,
        0
      ],
      "name": "Bridge across the Mitheithel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:01:26.591Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Changed: HS.822 (data/overlays/heights_hand.json), Before a Wooden Bridge 11897 level with Trail by the Bridge 11923, so the bridge 11924 (deck 2.65) lands on both banks (11897 was at 1.05, the deck hung 1.6 over it). See MAPEDIT.1106. Needs a bake.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> The terrain of the eastern room need to be raised, then the bridge will make landing on the eastern side

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-21 by MAPEDIT.1338

One bank: the bridge 11924 landing at 11897. Audit 2026-12-21, reviewed by Fable.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1347 (Rooms whose words say dry land or a dry bed are still laid as water, and a bridge gets no bank there).

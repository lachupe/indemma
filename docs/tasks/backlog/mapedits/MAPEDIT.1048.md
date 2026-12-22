---
id: "MAPEDIT.1048"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7d377a216f5432e8119b552daebe9892"
requested_at: "2026-11-19T00:12:20Z"
closed: "2026-12-02"
---

# MAPEDIT.1048 — correction place in N D of the 109291

## Request and captured context

```json
{
  "context": {
    "current_room": "109292",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109292"
  },
  "created_at": "2026-11-19T00:12:20Z",
  "description": "correction place in N D of the 109291",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7d377a216f5432e8119b552daebe9892",
  "rooms": [
    {
      "authored": {
        "centre": [
          514,
          -73
        ],
        "frame": "space:entrance-to-a-tunnel",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:entrance-to-a-tunnel",
        "position": [
          514,
          -73,
          -2
        ]
      },
      "key": "fp:ce176b5453a8",
      "map_id": "109292",
      "mmapper_cell": [
        514,
        -73,
        0
      ],
      "name": "Submerged Cavern"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:12:25.331Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Submerged Cavern 109292 is placed a cell north of End of a Tunnel 109291 and a storey under it, in the tunnel's frame (space:entrance-to-a-tunnel; it stood a cell west and a cell south). Spec hand_20261119_mirkwood_west.json. Undo: drop the 109292 line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> It is below, but now i cannot see the room. Place it so it is visible, even is its lower.

Capture rooms: 109292, 1048, 109291

## Acceptance 2026-12-01: done

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still not quite, filed anopther ticket

## Root cause (2026-12-02)

Covered by FIX.791 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

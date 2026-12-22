---
id: "MAPEDIT.909"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b3db7a46d53befd55ca142b74d02da48"
requested_at: "2026-11-17T13:44:39Z"
closed: "2026-11-27"
---

# MAPEDIT.909 — there are two bridges flickering one over the other

## Request and captured context

```json
{
  "context": {
    "current_room": "3184",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3184"
  },
  "created_at": "2026-11-17T13:44:39Z",
  "description": "there are two bridges flickering one over the other",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b3db7a46d53befd55ca142b74d02da48",
  "rooms": [
    {
      "authored": {
        "centre": [
          188,
          -78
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
          188,
          -78,
          0.667043507099152
        ]
      },
      "key": "mume:1489760",
      "map_id": "3184",
      "mmapper_cell": [
        188,
        -78,
        0
      ],
      "name": "Brandywine Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T13:44:50.148Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Flicker 2026-11-22 (branch fix/broken-ground, hand-over; the user's look pending)

Cause: the bridge's abutments (BridgeAbutment.add_wall()) drew their top where the bank's edge is held at the deck's
underside, flush with the deck and the bridge model's own masonry there, hidden under the deck. Fix: no top is built where it is
held there (the hidden duplicate is not built). 3184: 6 pairs of fighting meshes (70 faces) before, 0 after (the abutment tops
no longer drawn on this bridge).
Probe: `tools/deck_surfaces_probe.gd --rooms=3184` (faces of two meshes within 0.03 of each other): before
`storage/tmp/brokenground/fights.txt`, after `fights_after.txt` (arch). Runtime only, no bake.

---
id: "MAPEDIT.968"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "aa2068fa0d76327396622bd5296ac585"
requested_at: "2026-11-17T22:12:38Z"
closed: "2026-11-20"
---

# MAPEDIT.968 — actually, relayout this whole instance.

## Request and captured context

```json
{
  "context": {
    "current_room": "13743",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13743"
  },
  "created_at": "2026-11-17T22:12:38Z",
  "description": "actually, relayout this whole instance.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "aa2068fa0d76327396622bd5296ac585",
  "rooms": [
    {
      "authored": {
        "centre": [
          336,
          -203
        ],
        "frame": "space:deep-corridor-within-the-mine",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:deep-corridor-within-the-mine",
        "position": [
          336,
          -203,
          0
        ]
      },
      "key": "mume:4843434",
      "map_id": "13743",
      "mmapper_cell": [
        336,
        -203,
        0
      ],
      "name": "At the Bottom of a Long Shaft"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T22:12:44.074Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Related

MAPEDIT.965, 966 and 967 (13754 level with 1e; 13743 and 13751 below 1u) are the same instance's rooms, asked a few seconds
earlier; this ticket ("relayout this whole instance") covers them as one job.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_misty_mine.json: the Deep Corridor mine (18 rooms) is an instance laid out on three levels: the top (entrance 13752, 13761, Dusty Intersection 13753, Before a Dark Tunnel 13754 level with it west, Dirty Tunnel 13755), the middle (Half-way Up a Natural Fissure 13751 straight under 13754, the Wooden Lift 13756, Dusty Corner 13759, Cracked Dome 13758, Dust-filled Chamber 13757) and the bottom (At the Bottom of a Long Shaft 13743 straight under 13751, the junction 13744 and its corridors, Smooth Black Tunnel 13749 two cells deep so the chamber's way east comes down into it, the dead-end and the flooded tunnel; half cells where two rooms share a way). Undo: drop the spec's lines and apply again. Visual acceptance: pending.

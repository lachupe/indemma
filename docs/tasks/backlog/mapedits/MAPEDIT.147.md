---
id: "MAPEDIT.147"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.147"
owner: "unassigned"
request_id: "8dc782af904d36563341918d29abd24d"
requested_at: "2026-10-26T16:42:33Z"
closed: "2026-11-15"
---

# MAPEDIT.147 — It seems to me, this room, room 1w and 1e of it may be moved S E E of this. there is a perfect 3 roo

## Request and captured context

```json
{
  "context": {
    "current_room": "118662",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118662"
  },
  "created_at": "2026-10-26T16:42:33Z",
  "description": "It seems to me, this room, room 1w and 1e of it may be moved S E E of this. there is a perfect 3 room spot for them. THen room 118647, and 118662 will be able to move like S E, which will make the exit UP and DOWN in the room 118647 work properly. THe exit south in 118662 will be an entrace \"on the wall\" then",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8dc782af904d36563341918d29abd24d",
  "rooms": [
    {
      "authored": {
        "centre": [
          353.0,
          -139.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          353.0,
          -139.0,
          9.91847801208496
        ]
      },
      "key": "mume:11656483",
      "map_id": "118662",
      "mmapper_cell": [
        353,
        -139,
        0
      ],
      "name": "Mountain Slope"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Done earlier, without a note here: commit 05c1eb8f7 (MAPEDIT.142/147, place_by_hand apply) moved the spur's cluster one south two east (118662 and its neighbours, then 118647 so its up and down ways read); the lines with evidence MAPEDIT.147 are in data/overlays/layout_hand.json on origin/main 4bf449eb8. Undo: drop those lines. Status needs-verification until the user's look.

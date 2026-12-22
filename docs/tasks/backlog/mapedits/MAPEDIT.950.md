---
id: "MAPEDIT.950"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1b0a3809f1e8cf09c4707e60ef4bc9be"
requested_at: "2026-11-17T21:11:09Z"
closed: "2026-11-20"
---

# MAPEDIT.950 — make this room, 1n, n u, and north rooms one instance

## Request and captured context

```json
{
  "context": {
    "current_room": "98199",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "98199"
  },
  "created_at": "2026-11-17T21:11:09Z",
  "description": "make this room, 1n, n u, and north rooms one instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1b0a3809f1e8cf09c4707e60ef4bc9be",
  "rooms": [
    {
      "authored": {
        "centre": [
          459,
          -170
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          459,
          -170,
          1.13652181625366
        ]
      },
      "key": "mume:15147041",
      "map_id": "98199",
      "mmapper_cell": [
        468,
        -168,
        0
      ],
      "name": "On a Decaying Roof"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T21:11:14.862Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): space:threshold-to-a-shelter holds the four rooms (Threshold 98196, A Reconstructed Shelter 98197, the roofs 98198 and 98199) as one instance entered north from Narrow Dale 98043, the roof's way up to Dried Sea of Grass 98110 its second way. Spec tools/place_by_hand/hand_20261119_dried_sea.json. Undo: drop the space entry, apply again. Visual acceptance: pending.

---
id: "MAPEDIT.421"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "54959bc902a5247eb8a1843b98a029e6"
requested_at: "2026-11-07T01:29:18Z"
closed: "2026-11-15"
---

# MAPEDIT.421 — actually squeeze this room into the western one. And then move all room west of here one east. I mea

## Request and captured context

```json
{
  "context": {
    "current_room": "11566",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11566"
  },
  "created_at": "2026-11-07T01:29:18Z",
  "description": "actually squeeze this room into the western one. And then move all room west of here one east. I mean move the 1ws and following that also 2w 3s and also ww nn e. Move like this western block one east. This will close the gaps in the city internal and the jump between rooms next to the north gate",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "54959bc902a5247eb8a1843b98a029e6",
  "rooms": [
    {
      "authored": {
        "centre": [
          210,
          -190
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          210,
          -190,
          0
        ]
      },
      "key": "mume:7515738",
      "map_id": "11566",
      "mmapper_cell": [
        210,
        -190,
        0
      ],
      "name": "The Mail Office"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:29:23.455Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec tharbad.json: the west block (x 208-209, y -193..-188) one east, 11566 squeezed with 11565; added in the last commit, not yet pictured. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

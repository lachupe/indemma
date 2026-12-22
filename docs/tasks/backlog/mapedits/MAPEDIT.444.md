---
id: "MAPEDIT.444"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5eedf2e026cf146868b150a4c128f30c"
requested_at: "2026-11-07T01:52:39Z"
closed: "2026-11-14"
---

# MAPEDIT.444 — should be instance together with room d

## Request and captured context

```json
{
  "context": {
    "current_room": "119478",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119478"
  },
  "created_at": "2026-11-07T01:52:39Z",
  "description": "should be instance together with room d",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5eedf2e026cf146868b150a4c128f30c",
  "rooms": [
    {
      "authored": {
        "centre": [
          277,
          -160
        ],
        "frame": "space:a-subterranean-alcove",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-subterranean-alcove",
        "position": [
          277,
          -160,
          0
        ]
      },
      "key": "fp:e8c352e6d206",
      "map_id": "119478",
      "mmapper_cell": [
        277,
        -160,
        0
      ],
      "name": "A Subterranean Alcove"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:57:07.181Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Subterranean Alcove an instance; 'together with room d' left: the room below belongs to the torrent instance. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): the rules' nested cave space of the Subterranean Alcove (space:a-subterranean-alcove) turned down: the alcove is a room of the In the Rushing Torrent instance with In an Underground Spring (119477), the room down from it. Undo: drop the rejection.

Triage 2026-11-07 (map-edit coordinator): batch B's outcome above landed with tonight's package; waits for the user's look.

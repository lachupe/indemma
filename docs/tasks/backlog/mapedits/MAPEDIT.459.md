---
id: "MAPEDIT.459"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e721b2d226839c52e5865bcef0847809"
requested_at: "2026-11-07T01:13:36Z"
closed: "2026-11-28"
---

# MAPEDIT.459 — this whole place got to be an instance! including the room east i guess

## Request and captured context

```json
{
  "context": {
    "current_room": "11465",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11465"
  },
  "created_at": "2026-11-07T01:13:36Z",
  "description": "this whole place got to be an instance! including the room east i guess",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e721b2d226839c52e5865bcef0847809",
  "rooms": [
    {
      "authored": {
        "centre": [
          233.0,
          -174.0
        ],
        "frame": "space:the-entrance-hall-3",
        "size": [
          1.0,
          1.0
        ],
        "storey": 3
      },
      "display": {
        "frame": "",
        "position": [
          234.0,
          -173.0,
          3.90778255462646
        ]
      },
      "key": "mume:4625539",
      "map_id": "11465",
      "mmapper_cell": [
        235,
        -170,
        0
      ],
      "name": "Secret Chamber"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): On the Castle Battlements (11466) added to the keep instance of 409 (space:the-entrance-hall-3), beside the attic it opens from; 408's raise of it in the world taken back. Its climbs from 11426/11427 are ways into the instance. Undo: drop the `add` and put back 408's line. Visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already done on main (castle battlements joined the keep instance, hand_20261115_castle_keep.json); no new edit. Not staged.

Capture rooms: 11465 11466

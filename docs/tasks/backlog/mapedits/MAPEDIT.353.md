---
id: "MAPEDIT.353"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fd3f4e80a29ebaa125ebdb8c072e0998"
requested_at: "2026-11-07T00:30:55Z"
closed: "2026-11-15"
---

# MAPEDIT.353 — the entrance to the south is again very distance, like a room away and yet it also just stands there

## Request and captured context

```json
{
  "context": {
    "current_room": "120597",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120597"
  },
  "created_at": "2026-11-07T00:30:55Z",
  "description": "the entrance to the south is again very distance, like a room away and yet it also just stands there almost in the open.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "fd3f4e80a29ebaa125ebdb8c072e0998",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -106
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
          214,
          -106,
          2.82863450050354
        ]
      },
      "key": "mume:2620519",
      "map_id": "120597",
      "mmapper_cell": [
        214,
        -106,
        0
      ],
      "name": "Field in Front of the Ruins"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:31:01.150Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Ruins' way in moved onto the south side of Field in Front of the Ruins (portal 214,-106.25) instead of a cell away. Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).

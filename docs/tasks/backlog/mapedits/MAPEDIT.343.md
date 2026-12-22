---
id: "MAPEDIT.343"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "da8f041847b9b79cef64a2ed28255421"
requested_at: "2026-11-07T00:16:47Z"
closed: "2026-11-15"
---

# MAPEDIT.343 — and this and eastern rooms are NOT parts of the instance, but parts of the world E E

## Request and captured context

```json
{
  "context": {
    "current_room": "17396",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17396"
  },
  "created_at": "2026-11-07T00:16:47Z",
  "description": "and this and eastern rooms are NOT parts of the instance, but parts of the world E E",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "da8f041847b9b79cef64a2ed28255421",
  "rooms": [
    {
      "authored": {
        "centre": [
          188,
          -125
        ],
        "frame": "space:the-cave-by-the-spring",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-cave-by-the-spring",
        "position": [
          188,
          -125,
          0
        ]
      },
      "key": "mume:1534118",
      "map_id": "17396",
      "mmapper_cell": [
        188,
        -125,
        0
      ],
      "name": "The Waterfall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:16:52.945Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): The Cave by the Spring space is rejected: Waterfall 17396 and its eastern room stand in the world. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

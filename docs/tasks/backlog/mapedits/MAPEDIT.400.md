---
id: "MAPEDIT.400"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dd72ff8e84054a52427881e92ae7b6e7"
requested_at: "2026-11-07T01:06:31Z"
closed: "2026-11-15"
---

# MAPEDIT.400 — the citz is here to the east, but its is invisible

## Request and captured context

```json
{
  "context": {
    "current_room": "11262",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11262"
  },
  "created_at": "2026-11-07T01:06:31Z",
  "description": "the citz is here to the east, but its is invisible",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dd72ff8e84054a52427881e92ae7b6e7",
  "rooms": [
    {
      "authored": {
        "centre": [
          247,
          -175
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
          247,
          -175,
          -0.023173913359642
        ]
      },
      "key": "mume:2819588",
      "map_id": "11262",
      "mmapper_cell": [
        247,
        -175,
        0
      ],
      "name": "The Greyflood"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:51:22.210Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec tharbad.json space:tharbad portal: Tharbad's icon 2 x 3 cells (247..248,-174..-172) from outside, rooms stay in place (the user: "Icon from outside"). Not yet pictured. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

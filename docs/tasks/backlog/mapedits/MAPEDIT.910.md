---
id: "MAPEDIT.910"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ed2316fe5d31a88ea6bd2bd230d23702"
requested_at: "2026-11-17T13:46:05Z"
---

# MAPEDIT.910 — hmm, this room looks full open from the outside. How do we solve this usually? I hesitate to put it 

## Request and captured context

```json
{
  "context": {
    "current_room": "3129",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3129"
  },
  "created_at": "2026-11-17T13:46:05Z",
  "description": "hmm, this room looks full open from the outside. How do we solve this usually? I hesitate to put it into an instance, but i would like this room to have a nice cover. Shall we wait for cave systems work?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ed2316fe5d31a88ea6bd2bd230d23702",
  "rooms": [
    {
      "authored": {
        "centre": [
          191,
          -80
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
          191,
          -80,
          0.74388587474823
        ]
      },
      "key": "mume:12720272",
      "map_id": "3129",
      "mmapper_cell": [
        191,
        -80,
        0
      ],
      "name": "Tunnel under the Hedge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T13:46:10.610Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o910): 3129 now has its walls (no roof): from outside a walled box. The cover the user asks for is a model or cave question (FEAT), not a wall. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: keep open, narrowed to a cover for the room: 3129 is a walled box without a roof and looks fully open from outside; the ask is a roof or cover (a model or cave question), not the walls.

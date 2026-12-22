---
id: "MAPEDIT.894"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d3c63cf938993589d8de63147b975dda"
requested_at: "2026-11-16T21:22:07Z"
closed: "2026-11-18"
---

# MAPEDIT.894 — actually the castle may also start here, including this room, room south, N E N etc

## Request and captured context

```json
{
  "context": {
    "current_room": "11446",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11446"
  },
  "created_at": "2026-11-16T21:22:07Z",
  "description": "actually the castle may also start here, including this room, room south, N E N etc",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d3c63cf938993589d8de63147b975dda",
  "rooms": [
    {
      "authored": {
        "centre": [
          231,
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
          231,
          -175,
          1.22537362575531
        ]
      },
      "key": "mume:12314225",
      "map_id": "11446",
      "mmapper_cell": [
        231,
        -175,
        0
      ],
      "name": "At the Outer Castlegate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:22:14.738Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): The castle space space:the-entrance-hall-3 now starts at the outer gate: adds 11446, 11447, 11448, 11451, 11450, 11458, 11459 (and 11449, 11452 as the user's "etc"), rejects old-guardpost, old-barracks and the-castle-stables, front 99279 east, keep portal 5x5 at [233,-174] (spec hand_20261116_castle_gate.json). Risk: the keep model stretched from 3x3 to 5x5. Undo: drop the spec. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.

## Acceptance 2026-11-17: done

The user's words (tools/accept.py, 2026-11-17-1543.json):

> This is great. we might thought need a proper castle wall kit or something?

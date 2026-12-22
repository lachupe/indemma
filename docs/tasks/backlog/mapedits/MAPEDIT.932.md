---
id: "MAPEDIT.932"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "eb51c46b4e79ee75e8eac49dd3487446"
requested_at: "2026-11-17T14:42:47Z"
superseded_by: "MAPEDIT.672"
closed: "2026-12-21"
---

# MAPEDIT.932 — still, no ruins? Citadel?

## Request and captured context

```json
{
  "context": {
    "current_room": "4574",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4574"
  },
  "created_at": "2026-11-17T14:42:47Z",
  "description": "still, no ruins? Citadel?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "eb51c46b4e79ee75e8eac49dd3487446",
  "rooms": [
    {
      "authored": {
        "centre": [
          234,
          -81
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
          234,
          -81,
          1.95482337474823
        ]
      },
      "key": "mume:13768167",
      "map_id": "4574",
      "mmapper_cell": [
        234,
        -81,
        0
      ],
      "name": "Ruins of a Citadel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:43:06.536Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

See also (ticket cleanup 2026-12-01): MAPEDIT.672 and MAPEDIT.726 (the same citadel ruins, both at shots). Same room, related ask: the verifier judges them together.

## Superseded 2026-12-21 by MAPEDIT.672

A re-report of the same ruin, room 4574. Audit 2026-12-21, reviewed by Fable.

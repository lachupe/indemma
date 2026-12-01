---
id: "MAPEDIT.1110"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "de09e3f8a904b12b0ab92a810dbd3296"
requested_at: "2026-11-20T00:11:05Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1110 — west is still not a mill, but a tower. Something is wrong with assignemtns

## Request and captured context

```json
{
  "context": {
    "current_room": "117336",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117336"
  },
  "created_at": "2026-11-20T00:11:05Z",
  "description": "west is still not a mill, but a tower. Something is wrong with assignemtns",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "de09e3f8a904b12b0ab92a810dbd3296",
  "rooms": [
    {
      "authored": {
        "centre": [
          210.25,
          -60
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          210,
          -60,
          0.871688187122345
        ]
      },
      "key": "mume:3725128",
      "map_id": "117336",
      "mmapper_cell": [
        210,
        -60,
        0
      ],
      "name": "Before a Large Mill"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:11:10.664Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): icon wrong kind or size (special objects): the class is FEAT.287; fixed with it.

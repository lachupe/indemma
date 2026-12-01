---
id: "MAPEDIT.1151"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e615ee2779e03ca0abb3dd6ec5aa7769"
requested_at: "2026-11-20T22:35:29Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1151 — the gate to the west is still some good 10 meters above the earth

## Request and captured context

```json
{
  "context": {
    "current_room": "86",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "86"
  },
  "created_at": "2026-11-20T22:35:29Z",
  "description": "the gate to the west is still some good 10 meters above the earth",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e615ee2779e03ca0abb3dd6ec5aa7769",
  "rooms": [
    {
      "authored": {
        "centre": [
          32,
          -45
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
          32,
          -45,
          10.1188859939575
        ]
      },
      "key": "mume:9349375",
      "map_id": "86",
      "mmapper_cell": [
        32,
        -45,
        0
      ],
      "name": "Marble Staircase"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a89befff",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T22:35:35.366Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: B. A door or gate does not meet its opening (route: cave-mouth and door work)
Note: the gate stands about 10 m above the ground; recheck after MAPEDIT.1149 lowers room 86

---
id: "MAPEDIT.1157"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c69e6798c15fa5781e182e33ec223a63"
requested_at: "2026-11-22T22:53:07Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1157 — this room, has way too many stands with weapons or weapon racks.

## Request and captured context

```json
{
  "context": {
    "current_room": "18",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "18"
  },
  "created_at": "2026-11-22T22:53:07Z",
  "description": "this room, has way too many stands with weapons or weapon racks.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c69e6798c15fa5781e182e33ec223a63",
  "rooms": [
    {
      "authored": {
        "centre": [
          30,
          -39
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          30,
          -39,
          -2
        ]
      },
      "key": "fp:f8149276651c",
      "map_id": "18",
      "mmapper_cell": [
        30,
        -35,
        0
      ],
      "name": "Felak Baruk"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-22T22:53:12.634Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: E. Indoor rooms (route: map-edit batch, interiors)
Note: too many weapon stands and racks; one rule with 1158

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: the 20 weapon racks come from the reading's amount `many` ("axes hung from floor to ceiling"); a cap on racks in a room is one rule for 1157 and 1158, not a hand line.

---
id: "MAPEDIT.338"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "692f2447832c0a052923dc79ef4d2bbb"
requested_at: "2026-11-07T00:13:29Z"
closed: "2026-11-15"
---

# MAPEDIT.338 — I'd put this and souther room down half a step, so that the rooms W S E (and north of it) are spaced

## Request and captured context

```json
{
  "context": {
    "current_room": "17486",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17486"
  },
  "created_at": "2026-11-07T00:13:29Z",
  "description": "I'd put this and souther room down half a step, so that the rooms W S E (and north of it) are spaced a bit from this storey",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "692f2447832c0a052923dc79ef4d2bbb",
  "rooms": [
    {
      "authored": {
        "centre": [
          184,
          -131
        ],
        "frame": "space:the-catacombs",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-catacombs",
        "position": [
          184,
          -131,
          -1
        ]
      },
      "key": "mume:14520013",
      "map_id": "17486",
      "mmapper_cell": [
        183,
        -131,
        0
      ],
      "name": "The Tunnelcrossing"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:13:35.020Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Tunnelcrossing and the Hall of the Hobwill Chief half a step down (storey -1.5). Undo: drop the line in its spec. Visual acceptance: pending.

## Related

Sent through the share Worker (FEAT.125).

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

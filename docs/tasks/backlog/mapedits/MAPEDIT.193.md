---
id: "MAPEDIT.193"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8522854ac32a58d2deec3c4d06b85ef7"
requested_at: "2026-10-31T12:09:03Z"
---

# MAPEDIT.193 — where is the sarcophagus? It is mentioned in the description. It's an important piece of room and us

## Request and captured context

```json
{
  "context": {
    "current_room": "798",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "798"
  },
  "created_at": "2026-10-31T12:09:03Z",
  "description": "where is the sarcophagus? It is mentioned in the description. It's an important piece of room and usually also lootable. Add a ticket to make sure chests, sarcophagus and things like that - they might also pop up twice. Once in description, once as content of the room. Description provides more information about the placement, so it should be placed. content should provide information that it is actionable - examiner, open, get all sarcophagus etc",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8522854ac32a58d2deec3c4d06b85ef7",
  "rooms": [
    {
      "authored": {
        "centre": [
          34.0,
          -61.0
        ],
        "frame": "space:end-of-a-corridor-halls",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:end-of-a-corridor-halls",
        "position": [
          34.0,
          -61.0,
          -2.0
        ]
      },
      "key": "mume:6981772",
      "map_id": "798",
      "mmapper_cell": [
        34,
        -65,
        0
      ],
      "name": "Burial Chamber"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 2026-10-31

The container rule is FEAT.166; this room's sarcophagus is its first acceptance.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.166.

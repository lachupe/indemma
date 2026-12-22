---
id: "MAPEDIT.335"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "629377f342fe21f1ca4e59c6b4056b9c"
requested_at: "2026-11-07T00:02:22Z"
closed: "2026-11-15"
---

# MAPEDIT.335 — all of this is not a legendhome, its an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "17482",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17482"
  },
  "created_at": "2026-11-07T00:02:22Z",
  "description": "all of this is not a legendhome, its an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "629377f342fe21f1ca4e59c6b4056b9c",
  "rooms": [
    {
      "authored": {
        "centre": [
          184,
          -128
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
          -128,
          -1
        ]
      },
      "key": "mume:15938775",
      "map_id": "17482",
      "mmapper_cell": [
        183,
        -128,
        0
      ],
      "name": "The Ledge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:02:27.990Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): the Catacombs is an instance now (shaft in the hill), not a legendhome: spec hand_20261107_barrows.json. Undo: drop the line in its spec. Visual acceptance: pending.

## Related

Sent through the share Worker (FEAT.125).

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

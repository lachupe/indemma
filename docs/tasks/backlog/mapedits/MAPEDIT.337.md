---
id: "MAPEDIT.337"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bb2adbd728fab746077ac92ce41d3fad"
requested_at: "2026-11-07T00:12:47Z"
closed: "2026-11-15"
---

# MAPEDIT.337 — this rooms need to be place 2west and one UP, and be above the main tunnel. Exit west and returning 

## Request and captured context

```json
{
  "context": {
    "current_room": "17493",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17493"
  },
  "created_at": "2026-11-07T00:12:47Z",
  "description": "this rooms need to be place 2west and one UP, and be above the main tunnel. Exit west and returning exit east should be connected somehow, through a ledge or stair",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bb2adbd728fab746077ac92ce41d3fad",
  "rooms": [
    {
      "authored": {
        "centre": [
          186,
          -132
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
          186,
          -132,
          -1
        ]
      },
      "key": "mume:7621998",
      "map_id": "17493",
      "mmapper_cell": [
        185,
        -132,
        0
      ],
      "name": "The Ventilation Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:12:52.396Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Ventilation Room 2 west, one storey up, above the Hall of the Hobwill Chief; the west/east ways now climb a step. The shaft's up/down ways to 17500/17502 are stairs over the gap. Undo: drop the line in its spec. Visual acceptance: pending.

## Related

Sent through the share Worker (FEAT.125).

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

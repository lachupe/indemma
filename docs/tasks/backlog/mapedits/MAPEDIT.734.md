---
id: "MAPEDIT.734"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "95fa851232aa7e1f0dee6c58c7ab50f6"
requested_at: "2026-11-14T16:10:11Z"
closed: "2026-11-18"
---

# MAPEDIT.734 — also north is a DOOR, not a stonedoor. Why do we have this strange default stone slab standing every

## Request and captured context

```json
{
  "context": {
    "current_room": "5098",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5098"
  },
  "created_at": "2026-11-14T16:10:11Z",
  "description": "also north is a DOOR, not a stonedoor. Why do we have this strange default stone slab standing everywhere as default?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "95fa851232aa7e1f0dee6c58c7ab50f6",
  "rooms": [
    {
      "authored": {
        "centre": [
          266,
          -86
        ],
        "frame": "space:the-old-castle-of-the-lone-lands",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-old-castle-of-the-lone-lands",
        "position": [
          266,
          -86,
          0
        ]
      },
      "key": "mume:10195447",
      "map_id": "5098",
      "mmapper_cell": [
        266,
        -86,
        0
      ],
      "name": "The Kitchen and Stores"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:10:16.754Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Closed 2026-11-17: merged into FIX.483

The user, 2026-11-17: "combine existing tickets, no need to create new ones. May be merge the descriptions." and, on the proposal to close the outdated ones, "Yes, do both".
The request words are copied verbatim into FIX.483 (section "Merged in 2026-11-17: MAPEDIT.734 ..."); this record is kept as evidence, status superseded by FIX.483.

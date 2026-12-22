---
id: "MAPEDIT.1056"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a9c1d23e22bd1297d8bdd0bfb681d100"
requested_at: "2026-11-19T00:24:38Z"
closed: "2026-11-20"
---

# MAPEDIT.1056 — place it right above parent room

## Request and captured context

```json
{
  "context": {
    "current_room": "106520",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106520"
  },
  "created_at": "2026-11-19T00:24:38Z",
  "description": "place it right above parent room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a9c1d23e22bd1297d8bdd0bfb681d100",
  "rooms": [
    {
      "authored": {
        "centre": [
          526,
          -91
        ],
        "frame": "space:inside-a-dark-trunk",
        "size": [
          1,
          1
        ],
        "storey": 3
      },
      "display": {
        "frame": "space:inside-a-dark-trunk",
        "position": [
          526,
          -91,
          3
        ]
      },
      "key": "fp:8829868406c8",
      "map_id": "106520",
      "mmapper_cell": [
        526,
        -88,
        0
      ],
      "name": "On top of the Highest Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:24:44.178Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): No change: in the layout On top of the Highest Tree 106520 already stands straight over its only room, Platform among the Tree Tops 106519 (both at 526,-91 in the trunk's frame, storeys 3 and 2).

Left 2026-11-19: needs a look: whatever the picture shows (the trunk is drawn as the rule's miniature at its stairwell) is a drawing matter, not a placement. Visual acceptance: pending.

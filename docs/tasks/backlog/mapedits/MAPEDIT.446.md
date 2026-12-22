---
id: "MAPEDIT.446"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "42f74a792e29c6d9642e14ff95f1c2e5"
requested_at: "2026-11-07T01:54:12Z"
closed: "2026-11-14"
---

# MAPEDIT.446 — i guess this room should be higher and instance 1s of it should be on the river coast hillside as an

## Request and captured context

```json
{
  "context": {
    "current_room": "12141",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12141"
  },
  "created_at": "2026-11-07T01:54:12Z",
  "description": "i guess this room should be higher and instance 1s of it should be on the river coast hillside as an entrance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "42f74a792e29c6d9642e14ff95f1c2e5",
  "rooms": [
    {
      "authored": {
        "centre": [
          275,
          -170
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
          275,
          -170,
          0.338506281375885
        ]
      },
      "key": "mume:16311339",
      "map_id": "12141",
      "mmapper_cell": [
        275,
        -170,
        0
      ],
      "name": "Road of the Smiths"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:54:18.205Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): entrance done (see 445); raising the Road of the Smiths a storey made 3 new arrows, so not done: needs a height statement. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): height statement HS.165: Road of the Smiths (12141) at least 1.5 units over the Flooded Valley (12192), its words' "earthen levee". After the next bake. Undo: drop HS.165.

Triage 2026-11-07 (map-edit coordinator): batch B's outcome above landed with tonight's package; waits for the user's look.

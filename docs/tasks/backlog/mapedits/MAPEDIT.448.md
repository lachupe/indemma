---
id: "MAPEDIT.448"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "38603652af74ec3162b03130a11f4945"
requested_at: "2026-11-01T11:44:34Z"
closed: "2026-11-15"
---

# MAPEDIT.448 — There is one building, no need to place cottages all over it in this and adjacent rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "15125",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15125"
  },
  "created_at": "2026-11-01T11:44:34Z",
  "description": "There is one building, no need to place cottages all over it in this and adjacent rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "38603652af74ec3162b03130a11f4945",
  "rooms": [
    {
      "authored": {
        "centre": [
          364.0,
          -148.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          364.0,
          -148.0,
          12.03125
        ]
      },
      "key": "mume:3857522",
      "map_id": "15125",
      "mmapper_cell": [
        364,
        -148,
        0
      ],
      "name": "Backyard"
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): already holds on main c96d78170 (FIX.340: no house frontage where the building the words name is drawn next door): the room records of the 2026-11-12 bake draw no building prop in Backyard 15124/15125 or The East Wall of the Strange Building 15127; the one building is The Huge Wooden Building 15120/15121. No edit. Undo: nothing to undo. Visual acceptance: pending.

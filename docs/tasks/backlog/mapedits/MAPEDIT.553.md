---
id: "MAPEDIT.553"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4927adbe939cfd9cb551d0fa2b6bfb0b"
requested_at: "2026-11-09T23:09:10Z"
closed: "2026-11-14"
---

# MAPEDIT.553 — this and up exit room are not a miniature. Up is on top of the rock or hill, this is squeezed in wit

## Request and captured context

```json
{
  "context": {
    "current_room": "14720",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14720"
  },
  "created_at": "2026-11-09T23:09:10Z",
  "description": "this and up exit room are not a miniature. Up is on top of the rock or hill, this is squeezed in with this room and S D of the top room. room down is an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4927adbe939cfd9cb551d0fa2b6bfb0b",
  "rooms": [
    {
      "authored": {
        "centre": [
          349.0,
          -160.0
        ],
        "frame": "space:crevice-in-the-rock",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          348.0,
          -160.0,
          4.63654327392578
        ]
      },
      "key": "mume:15679114",
      "map_id": "14720",
      "mmapper_cell": [
        349,
        -160,
        0
      ],
      "name": "Crevice in the Rock"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch B4 2026-11-10, spec `tools/place_by_hand/hand_20261110_rocks_b4.json`, branch mapedit/rocks-b4): the Crevice in the Rock 14720 and The Rock Top 14719 are no longer a miniature. The rules' tower (space:crevice-in-the-rock) is turned down, so both are full world rooms in their own cells: the Crevice at (349,-160), where A Rocky Riverbank 14709's way north meets it, and The Rock Top on the rock at (348,-160), raised a storey by its own height. They no longer share one cell. The room down, the Deformed Rock Tunnel 109572, is now an instance with the fort behind it: space:concealed-fort-in-the-rock (109572, 109573, 109574, 109581, 109583 and the Small Ledge 109584), entered by the Crevice's way down. The rules' cave space:crown-of-a-fort is turned down. These rooms were in the tower and cave spaces, never in world cells, so no land cell is emptied.
Choice: "S D of the top room" would put the Crevice south of the Rock Top. South of the rock (348,-161) is Path around a Rock 14710, so the Crevice keeps its MMapper cell east of the rock, where 14709's way north meets it. The way up to the Rock Top is a diagonal (west and up). The Small Ledge 109584 (its way down lands in the Crevice) went into the instance instead of standing alone in the world.
Ways that do not meet (by design): 14720 up to 14719 (beside it, a storey up by height); 14720 down / 109584 down / 109572 up (through the instance).
Undo: drop the three spaces entries (crevice-in-the-rock, crown-of-a-fort, concealed-fort-in-the-rock) from the spec and apply again, or take them out of data/overlays/layout_hand.json.
Visual acceptance: pending (the user's look after the landing).

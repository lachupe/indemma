---
id: "MAPEDIT.560"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d3c15fb9fc9bb47b007323bd3cf3b9ef"
requested_at: "2026-11-09T23:18:44Z"
closed: "2026-11-14"
---

# MAPEDIT.560 — make this and western room an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "118614",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118614"
  },
  "created_at": "2026-11-09T23:18:44Z",
  "description": "make this and western room an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d3c15fb9fc9bb47b007323bd3cf3b9ef",
  "rooms": [
    {
      "authored": {
        "centre": [
          362.0,
          -108.0
        ],
        "frame": "space:decrepit-stable",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          370.0,
          -108.0,
          1.82354342937469
        ]
      },
      "key": "mume:9368822",
      "map_id": "118614",
      "mmapper_cell": [
        362,
        -108,
        0
      ],
      "name": "Decrepit Stable"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: space:decrepit-stable (Decrepit Stable 118614, Derelict Shed 118615) is an instance, entered west from Ancient Broken Road 117032. Its rooms stood in the rules' house, not in world cells (their cell is 117032's), so no land cell is emptied. Spec tools/place_by_hand/hand_20261110_broken_road_b5.json (batch hand-20261110-broken-road-b5, mapedits B5, 2026-11-10). Undo: drop the line or entry from the spec and re-apply. Visual acceptance: pending the user's look.

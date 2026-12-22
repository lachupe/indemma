---
id: "MAPEDIT.518"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "97176375af4fa504e109128ef9ee214e"
requested_at: "2026-11-07T17:50:31Z"
closed: "2026-11-14"
---

# MAPEDIT.518 — turns out this room is taken in the world and the icon for the village has to me placed west and squ

## Request and captured context

```json
{
  "context": {
    "current_room": "120595",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120595"
  },
  "created_at": "2026-11-07T17:50:31Z",
  "description": "turns out this room is taken in the world and the icon for the village has to me placed west and squeezed in",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "97176375af4fa504e109128ef9ee214e",
  "rooms": [
    {
      "authored": {
        "centre": [
          216.0,
          -105.0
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
          216.0,
          -105.0,
          3.9673912525177
        ]
      },
      "key": "mume:14677824",
      "map_id": "120595",
      "mmapper_cell": [
        216,
        -105,
        0
      ],
      "name": "South Downs"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A follow-up 2026-11-07, the farm village's model is squeezed into the east half of Hills before a Gate 120584 (0.6 wide), west of South Downs 120595, which is a world room. Undo: drop the portal's at and size lines. Spec tools/place_by_hand/hand_20261107_greenway.json. Visual acceptance: pending the user's look.

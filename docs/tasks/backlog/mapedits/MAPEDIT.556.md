---
id: "MAPEDIT.556"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "49ef4aa72c7f950214e15df09cb429ed"
requested_at: "2026-11-09T23:14:26Z"
closed: "2026-11-14"
---

# MAPEDIT.556 — place this and rooms west and 2 west on up from 14872 and then west of it

## Request and captured context

```json
{
  "context": {
    "current_room": "15009",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15009"
  },
  "created_at": "2026-11-09T23:14:26Z",
  "description": "place this and rooms west and 2 west on up from 14872 and then west of it",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "49ef4aa72c7f950214e15df09cb429ed",
  "rooms": [
    {
      "authored": {
        "centre": [
          348.0,
          -151.0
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
          348.0,
          -151.0,
          3.57846474647522
        ]
      },
      "key": "mume:762273",
      "map_id": "15009",
      "mmapper_cell": [
        348,
        -151,
        0
      ],
      "name": "Path Along a Ridge"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch B4 2026-11-10, spec `tools/place_by_hand/hand_20261110_rocks_b4.json`, branch mapedit/rocks-b4): the three Path Along a Ridge rooms are a storey up from Holly Covered Hills 14872 and run west from there: 15009 at (348,-152, storey 1), 15008 at (347,-152, 1) and 15007 at (346,-152, 1). MMapper had drawn them on the hills' storey, two cells north.
Choice (by the user's layout rule, "visible and with diagonal connectors"): the ridge stands one cell north of 14872 rather than straight over it. That keeps 14872 open to the sky, and the way up is a diagonal connector. The cells under and on the ridge were free.
Ways that do not meet (by design): 14872 up to 15009 (diagonal); 15007 down to Rocky Hills 14865 at (345,-155), a long way down as before.
Undo: drop the lines of map:15007, 15008 and 15009 from the spec and apply again, or take them out of data/overlays/layout_hand.json.
Visual acceptance: pending (the user's look after the landing).

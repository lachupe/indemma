---
id: "MAPEDIT.302"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8ce1fad51d53aa80c0a192493ef73919"
requested_at: "2026-10-31T23:45:13Z"
closed: "2026-11-15"
---

# MAPEDIT.302 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "18072",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "18072"
  },
  "created_at": "2026-10-31T23:45:13Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8ce1fad51d53aa80c0a192493ef73919",
  "rooms": [
    {
      "authored": {
        "centre": [
          166.0,
          -70.0
        ],
        "frame": "space:living-room",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          174.0,
          -78.0,
          0.694208562374115
        ]
      },
      "key": "fp:13ec924502f8",
      "map_id": "18072",
      "mmapper_cell": [
        166,
        -70,
        0
      ],
      "name": "Living Room"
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


## Batch 2026-11-01

Became the legend home `space:a-small-garden` (display instance/legendhome, family legend), 3 rooms: 18071 A Small Garden, 18072 Living Room, 18073 A Cozy Bedroom. Front: 1919 Inside the Small Village of Frogmorton, north way, drawn only as a door in that room's side, taking no cell. The garden 18071 is the room entered from the village street, so it is the entrance and part of the home (the rules' space:a-small-garden held the three rooms already). Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:a-small-garden` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

---
id: "MAPEDIT.280"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "719bf685e8cb795d921761e8f51ed6fc"
requested_at: "2026-10-31T23:28:12Z"
closed: "2026-11-15"
---

# MAPEDIT.280 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "101422",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101422"
  },
  "created_at": "2026-10-31T23:28:12Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "719bf685e8cb795d921761e8f51ed6fc",
  "rooms": [
    {
      "authored": {
        "centre": [
          132.0,
          -86.0
        ],
        "frame": "space:anton-s-green-tower",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:anton-s-green-tower",
        "position": [
          132.0,
          -86.0,
          0.0
        ]
      },
      "key": "fp:d6c7f223404c",
      "map_id": "101422",
      "mmapper_cell": [
        132,
        -86,
        0
      ],
      "name": "Anton's Green Tower"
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

Became the legend home `space:anton-s-green-tower` (display instance/legendhome, family legend), 3 rooms: 101422 Anton's Green Tower, 101423 Inside the Green Tower, 101424 Top of Anton's Green Tower. Front: 1878 Road to the Grey Havens, north way, drawn only as a door in that room's side, taking no cell. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:anton-s-green-tower` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

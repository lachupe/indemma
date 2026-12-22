---
id: "MAPEDIT.238"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0b298e07a54bbe38aa858d55d8a2cedf"
requested_at: "2026-10-31T22:51:53Z"
closed: "2026-11-15"
---

# MAPEDIT.238 — i bet this is a legendhome!

## Request and captured context

```json
{
  "context": {
    "current_room": "101442",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101442"
  },
  "created_at": "2026-10-31T22:51:53Z",
  "description": "i bet this is a legendhome!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0b298e07a54bbe38aa858d55d8a2cedf",
  "rooms": [
    {
      "authored": {
        "centre": [
          44.25,
          -85.3330001831055
        ],
        "frame": "space:the-grey-havens",
        "size": [
          0.5,
          0.333330005407333
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          44.0,
          -85.0,
          0.0
        ]
      },
      "key": "fp:9a879081d93d",
      "map_id": "101442",
      "mmapper_cell": [
        45,
        -79,
        0
      ],
      "name": "An Ivy Covered Portico"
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

Became the legend home `space:the-ivy-covered-portico-home` (display instance/legendhome, family legend), 3 rooms: 101442 An Ivy Covered Portico, 101443 The Hall of Remembrance, 101444 A Moonlit Terrace. Front: 1636 Starlight Garden, east way, drawn only as a door in that room's side, taking no cell. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:the-ivy-covered-portico-home` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

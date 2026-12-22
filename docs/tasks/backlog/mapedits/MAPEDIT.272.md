---
id: "MAPEDIT.272"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d6070b3eecdcae0ac6c77e4e4fe10dd9"
requested_at: "2026-10-31T23:24:29Z"
closed: "2026-11-15"
---

# MAPEDIT.272 — also a legend home

## Request and captured context

```json
{
  "context": {
    "current_room": "119959",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119959"
  },
  "created_at": "2026-10-31T23:24:29Z",
  "description": "also a legend home",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d6070b3eecdcae0ac6c77e4e4fe10dd9",
  "rooms": [
    {
      "authored": {
        "centre": [
          115.0,
          -100.0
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
          115.0,
          -100.0,
          2.265625
        ]
      },
      "key": "fp:7f8bc5389a83",
      "map_id": "119959",
      "mmapper_cell": [
        115,
        -100,
        0
      ],
      "name": "Entranceway"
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

Became the legend home `space:entranceway-home` (display instance/legendhome, family legend), 4 rooms: 119959 Entranceway, 119960 Rock-covered Corridor, 119961 Secluded Bedroom, 119962 A Large Banquet Hall. Front: 2005 Far Downs, west way, drawn only as a door in that room's side, taking no cell. The rules' space:rock-covered-corridor (the three rooms west) is turned down: one home. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:entranceway-home` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

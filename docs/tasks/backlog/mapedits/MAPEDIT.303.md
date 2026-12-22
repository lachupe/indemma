---
id: "MAPEDIT.303"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "40780948c5e3e693ecad6563e6532ea6"
requested_at: "2026-10-31T23:46:24Z"
closed: "2026-11-15"
---

# MAPEDIT.303 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "114940",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "114940"
  },
  "created_at": "2026-10-31T23:46:24Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "40780948c5e3e693ecad6563e6532ea6",
  "rooms": [
    {
      "authored": {
        "centre": [
          176.0,
          -87.0
        ],
        "frame": "space:josie-s-smial",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          176.0,
          -84.0,
          0.82201087474823
        ]
      },
      "key": "fp:28b4735502d8",
      "map_id": "114940",
      "mmapper_cell": [
        176,
        -87,
        0
      ],
      "name": "Josie's Smial"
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

Became the legend home `space:josie-s-smial` (display instance/legendhome, family legend), 1 room: 114940 Josie's Smial. Front: 2840 Village of Woodhall, south way, drawn only as a door in that room's side, taking no cell. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:josie-s-smial` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

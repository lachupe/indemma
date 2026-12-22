---
id: "MAPEDIT.297"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e986efcff05b64675022f14132087646"
requested_at: "2026-10-31T23:41:01Z"
closed: "2026-11-15"
---

# MAPEDIT.297 — legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "114952",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "114952"
  },
  "created_at": "2026-10-31T23:41:01Z",
  "description": "legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e986efcff05b64675022f14132087646",
  "rooms": [
    {
      "authored": {
        "centre": [
          185.0,
          -63.0
        ],
        "frame": "space:rael-s-alcove",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          186.0,
          -64.0,
          1.35699725151062
        ]
      },
      "key": "mume:14255554",
      "map_id": "114952",
      "mmapper_cell": [
        185,
        -63,
        -1
      ],
      "name": "Rael's Alcove"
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

Became the legend home `space:rael-s-alcove` (display instance/legendhome, family legend), 1 room: 114952 Rael's Alcove. Front: 17235 Courtyard of the Waterside Inn, south way, drawn only as a door in that room's side, taking no cell. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:rael-s-alcove` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

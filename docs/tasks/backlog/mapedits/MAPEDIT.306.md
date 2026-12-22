---
id: "MAPEDIT.306"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "72c1428df19c4cb592b945bf56f9a150"
requested_at: "2026-10-31T23:48:44Z"
closed: "2026-11-15"
---

# MAPEDIT.306 — this is a legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "119747",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119747"
  },
  "created_at": "2026-10-31T23:48:44Z",
  "description": "this is a legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "72c1428df19c4cb592b945bf56f9a150",
  "rooms": [
    {
      "authored": {
        "centre": [
          182.0,
          -91.0
        ],
        "frame": "space:earthen-cottage",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          179.0,
          -88.0,
          0.412066906690598
        ]
      },
      "key": "mume:11999839",
      "map_id": "119747",
      "mmapper_cell": [
        182,
        -91,
        0
      ],
      "name": "Earthen Cottage"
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

Became the legend home `space:earthen-cottage` (display instance/legendhome, family legend), 3 rooms: 119747 Earthen Cottage, 119748 Well-appointed Smial, 119749 Luxurious Bedchamber. Front: 3176 In Front of the River Inn, east way, drawn only as a door in that room's side, taking no cell. Spec: tools/place_by_hand/hand_20261101_legend_homes.json (applied to data/overlays/layout_hand.json). Undo: drop the `space:earthen-cottage` entry from the spec and apply again (or drop it from the layer). Visual acceptance: pending the user's review.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

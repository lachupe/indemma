---
id: "MAPEDIT.185"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c444c46adaf0adb86fb2fc33443228ea"
requested_at: "2026-10-31T12:01:39Z"
closed: "2026-11-15"
---

# MAPEDIT.185 — this is also a legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "17260",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17260"
  },
  "created_at": "2026-10-31T12:01:39Z",
  "description": "this is also a legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c444c46adaf0adb86fb2fc33443228ea",
  "rooms": [
    {
      "authored": {
        "centre": [
          20.0,
          -44.0
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          20.0,
          -44.0,
          -1.0
        ]
      },
      "key": "fp:4cf16161b396",
      "map_id": "17260",
      "mmapper_cell": [
        19,
        -41,
        0
      ],
      "name": "The Entrance"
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

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_blue_mountains.json. space: The Entrance 17260 with 17677, 17678, a legend home behind 97326's west way. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

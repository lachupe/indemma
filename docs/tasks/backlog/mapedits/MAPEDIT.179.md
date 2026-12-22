---
id: "MAPEDIT.179"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "84f258611c300ee3b64ca048ad7955b4"
requested_at: "2026-10-31T11:55:26Z"
closed: "2026-11-15"
---

# MAPEDIT.179 — make this complex (all to the south of this room) a legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "84",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "84"
  },
  "created_at": "2026-10-31T11:55:26Z",
  "description": "make this complex (all to the south of this room) a legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "84f258611c300ee3b64ca048ad7955b4",
  "rooms": [
    {
      "authored": {
        "centre": [
          29.0,
          -47.0
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          29.0,
          -47.0,
          0.0
        ]
      },
      "key": "mume:12080617",
      "map_id": "84",
      "mmapper_cell": [
        29,
        -47,
        0
      ],
      "name": "A Big Pond"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_blue_mountains.json. space:the-cloister-home: the nine rooms south of A Big Pond 84, a legend home behind 84's south door (the old space:a-space-in-the-wild-2 rejected). Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8: space:the-cloister-home, family legend, behind 84's south door). Nothing left to implement; status needs-verification until the user's look.

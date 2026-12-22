---
id: "MAPEDIT.188"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cd811ec7cf6237f690fa4099fb52965e"
requested_at: "2026-10-31T12:03:16Z"
closed: "2026-11-15"
---

# MAPEDIT.188 — this is a legenhome

## Request and captured context

```json
{
  "context": {
    "current_room": "113425",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113425"
  },
  "created_at": "2026-10-31T12:03:16Z",
  "description": "this is a legenhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cd811ec7cf6237f690fa4099fb52965e",
  "rooms": [
    {
      "authored": {
        "centre": [
          19.0,
          -42.0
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
          19.0,
          -42.0,
          -1.0
        ]
      },
      "key": "fp:2b32834c40d1",
      "map_id": "113425",
      "mmapper_cell": [
        18,
        -39,
        0
      ],
      "name": "Nainn's Quarters"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_blue_mountains.json. Nainn's Quarters 113425 a legend home behind 97395's south way. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the legend home above is in main's data/overlays/layout_hand.json (origin/main 4bf449eb8; the ticket's room in a family legend, display instance space). Nothing left to implement; status needs-verification until the user's look.

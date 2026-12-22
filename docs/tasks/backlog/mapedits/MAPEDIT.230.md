---
id: "MAPEDIT.230"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "99f6943e9b0ee112be77d036edc2e95c"
requested_at: "2026-10-31T14:35:01Z"
closed: "2026-11-20"
---

# MAPEDIT.230 — i guess the rope bridge dropped here in actually connecting this room and room number 113155. So ple

## Request and captured context

```json
{
  "context": {
    "current_room": "113156",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113156"
  },
  "created_at": "2026-10-31T14:35:01Z",
  "description": "i guess the rope bridge dropped here in actually connecting this room and room number 113155. So please, squeeze it between this two rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "99f6943e9b0ee112be77d036edc2e95c",
  "rooms": [
    {
      "authored": {
        "centre": [
          88.0,
          -66.25
        ],
        "frame": "",
        "size": [
          1.0,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          88.0,
          -66.0,
          3.71263575553894
        ]
      },
      "key": "fp:737081d50e0d",
      "map_id": "113156",
      "mmapper_cell": [
        88,
        -66,
        0
      ],
      "name": "Meandering Ridgeline"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_tower_hills.json. The rope bridge 113774 squeezed between 113156 and 113155 (113155 its east half). Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> 113156 is the room the bridge (113774) should be squeezed in. Also BELOW the bridge should be a ravine, a crevice, opening which then joins the 113776, which can then actually also take more space (be below the bridge)

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): No new edit for the bridge: the rope bridge 113774 is squeezed into Meandering Ridgeline 113156's cell since 2026-11-15 (hand_20261031_tower_hills.json, 719b0782f). Left 2026-11-19: the ravine below the bridge (In a Ravine 113776 a whole cell a storey under the bridge, joined north to 113142) needs its line in tools/place_by_hand/arrows.json (A050), which this pack may not edit; for the coordinator. Visual acceptance: pending.

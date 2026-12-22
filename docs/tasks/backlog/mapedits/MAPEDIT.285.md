---
id: "MAPEDIT.285"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c3fb0fc41f55e1ad755cb03a739cf950"
requested_at: "2026-10-31T23:30:42Z"
closed: "2026-11-15"
---

# MAPEDIT.285 — this room should be 1n

## Request and captured context

```json
{
  "context": {
    "current_room": "110143",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110143"
  },
  "created_at": "2026-10-31T23:30:42Z",
  "description": "this room should be 1n",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c3fb0fc41f55e1ad755cb03a739cf950",
  "rooms": [
    {
      "authored": {
        "centre": [
          135.0,
          -89.0
        ],
        "frame": "space:michel-delving",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:michel-delving",
        "position": [
          135.0,
          -89.0,
          0.0
        ]
      },
      "key": "fp:edadfc1c6b3a",
      "map_id": "110143",
      "mmapper_cell": [
        135,
        -89,
        0
      ],
      "name": "Deeds, Writs and Records"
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

Deeds, Writs and Records 110143 is a world room now, squeezed into the east half of the Mayor's Office's cell (134,-88). Its old cell one north, (135,-88), is the Pawn Shop 110144, so 290's squeeze answers this. Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

## Status 2026-11-02 (ThinkPad worker, branch mapedit/thinkpad-1102)

Checked: the batch's move above is on origin/main 4bf449eb8 (data/overlays/layout_hand.json); no follow-up left in this record. Nothing left to implement; status needs-verification until the user's look.

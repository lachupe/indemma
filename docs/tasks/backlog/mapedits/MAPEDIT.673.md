---
id: "MAPEDIT.673"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c8dda47d0d9d65b9ef4a74595e40e15f"
requested_at: "2026-11-13T21:06:35Z"
closed: "2026-11-14"
---

# MAPEDIT.673 — this does not seem like TOP of the hill, the hill somehow continues south and south east. Fix

## Request and captured context

```json
{
  "context": {
    "current_room": "4470",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4470"
  },
  "created_at": "2026-11-13T21:06:35Z",
  "description": "this does not seem like TOP of the hill, the hill somehow continues south and south east. Fix",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c8dda47d0d9d65b9ef4a74595e40e15f",
  "rooms": [
    {
      "authored": {
        "centre": [
          233.0,
          -82.0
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
          233.0,
          -82.0,
          2.97044825553894
        ]
      },
      "key": "mume:12457644",
      "map_id": "4470",
      "mmapper_cell": [
        233,
        -82,
        0
      ],
      "name": "On Top of a Hill"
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

## Outcome 2026-11-14 (batch 4 Old East Road, branch mapedit/batch4-east-road)

Fixed (hand land). The hill goes on south and south-east of On Top of a Hill 4470 (about 3.0): LH.48 (233,-83, about 2.4, a little under the top) and LH.49 (234-235,-85/-84, about 1.5), rounded skirts down to the rooms round them; the Citadel crypt room 4599 keeps its floor. Undo: drop LH.48 and LH.49 from data/overlays/land_hand.json and bake again. Visual acceptance: pending (no captures or bake taken; hand land shows only after the next bake).

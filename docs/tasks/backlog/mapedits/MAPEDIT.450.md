---
id: "MAPEDIT.450"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6ed5dac66568f55c8cf5c09b45a2b9f0"
requested_at: "2026-11-01T11:46:21Z"
closed: "2026-12-12"
---

# MAPEDIT.450 — shouldnt rehorn be actually way closer to the north here?

## Request and captured context

```json
{
  "context": {
    "current_room": "15264",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15264"
  },
  "created_at": "2026-11-01T11:46:21Z",
  "description": "shouldnt rehorn be actually way closer to the north here?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6ed5dac66568f55c8cf5c09b45a2b9f0",
  "rooms": [
    {
      "authored": {
        "centre": [
          379.0,
          -150.0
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
          379.0,
          -150.0,
          25.3396739959717
        ]
      },
      "key": "mume:8458813",
      "map_id": "15264",
      "mmapper_cell": [
        379,
        -150,
        0
      ],
      "name": "The Redhorn Pass"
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): already holds on main 8a730438f (FEAT.227 Ridges B): Caradhras is one horn (data/overlays/land_hand.json LH.H1) at 378.5,-147.5, two and a half rooms north of this Redhorn Pass room 15264 (379,-150), and its check slope_over_walk holds the slope north-west of 15264 "much too steep to climb". No edit. Undo: nothing to undo. Visual acceptance: pending.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 15264 Redhorn Pass: steep brown slopes and a floating board roof on a post; no Redhorn peak readable to the north.

Look at: 15264-side-north, the board shelter on the post

Pictures:
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.450/15264-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.450/15264-side-north.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.450/15264-overview.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.450/15264-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/older-448-480 gone (2026-12-01); back to the open pool.

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 15264 "The Redhorn Pass" (MOUNTAINS, coord 379 -150): "the slope to the north-west remains much too steep to climb".
- Outcome 2026-11-14: data/overlays/land_hand.json LH.H1 puts the horn at 378.5,-147.5, two and a half rooms north, and slope_over_walk holds. Verification 2026-11-15 failed ("no Redhorn peak readable to the north"), branch since gone.
- Not established whether the peak reads now; no picture checked by me, so this is not claimed fixed.

### Remaining task

Confirm in a fresh capture from 15264 looking north that the Redhorn peak reads close (2.5 rooms); if not, raise LH.H1 or its visibility; then close.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

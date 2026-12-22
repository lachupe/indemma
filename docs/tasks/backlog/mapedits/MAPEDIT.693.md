---
id: "MAPEDIT.693"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "46b8a26987229a4aef7e9589876d7134"
requested_at: "2026-11-13T21:31:56Z"
closed: "2026-11-14"
---

# MAPEDIT.693 — this should be an instance already, including all rooms: E, E N, E E N, E E, E E S

## Request and captured context

```json
{
  "context": {
    "current_room": "5400",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5400"
  },
  "created_at": "2026-11-13T21:31:56Z",
  "description": "this should be an instance already, including all rooms: E, E N, E E N, E E, E E S",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "46b8a26987229a4aef7e9589876d7134",
  "rooms": [
    {
      "authored": {
        "centre": [
          296.0,
          -81.0
        ],
        "frame": "space:a-hollow-ridge",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          296.0,
          -83.0,
          0.2237608730793
        ]
      },
      "key": "mume:6832411",
      "map_id": "5400",
      "mmapper_cell": [
        296,
        -81,
        0
      ],
      "name": "Cave in the Hillside"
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

## Outcome 2026-11-14 (batch 6 of 2026-11-14, branch mapedit/batch6-caves)

The Hollow Ridge cave is an instance (`space:a-hollow-ridge`, display instance, spec tools/place_by_hand/hand_20261114_hollow_ridge.json) holding Cave in the Hillside
5400 and E 5401, E N 5402, E E N 5403, E E 5404, E E S 5405 (plus the pool, 694, and the stair, 697/698), entered south
from A Rocky Gully 5399: the cave-mouth stands inside 5399 against its south side ("To the south is a dark
cave-mouth"). The stoor village no longer belongs to it (its own instance, 699). The found rules' merge of the cave with
the village (S-8 "one place found in 2 pieces") is overridden by the hand's room list.
Undo: drop the hand entry `space:a-hollow-ridge` and its room lines (evidence ending "(tools/place_by_hand.py,
hand-20261114-hollow-ridge)"). Visual acceptance: pending.

Follow-up 2026-11-14 (package m1114p4b's gate): the space's stored village reading (it held the village's rooms) made its
site lay nothing (`lays_nothing` 12 over 11). A hand site row in data/overlays/instances_hand.json (`space:a-hollow-ridge`:
a cave, a rock-face mouth in the gully's south wall at 5399) takes over; the reading `a-hollow-ridge-7873421` is marked stale
in tests/test_place_reading.py ("Re-read the place"). The spec's 5400 line states `at`, no `was` (FIX.501).
Undo: drop that row and the STALE_READINGS line.

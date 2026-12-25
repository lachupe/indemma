---
id: "MAPEDIT.196"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3328c66a48e624b91a8059282511689b"
requested_at: "2026-10-31T12:20:16Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.196 — this dock is still blinking like crazy, because it touches the ground below it. Most proper decision

## Request and captured context

```json
{
  "context": {
    "current_room": "709",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "709"
  },
  "created_at": "2026-10-31T12:20:16Z",
  "description": "this dock is still blinking like crazy, because it touches the ground below it. Most proper decision is to actually GET RID of the earth below it - there is water. This is a dock on the water adjoint to the house",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3328c66a48e624b91a8059282511689b",
  "rooms": [
    {
      "authored": {
        "centre": [
          41.0,
          -46.0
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
          41.0,
          -46.0,
          5.14945650100708
        ]
      },
      "key": "fp:e060fc241010",
      "map_id": "709",
      "mmapper_cell": [
        41,
        -46,
        0
      ],
      "name": "On a Dock"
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

Routed to the water track (the Coordinator's BAKE.5 with FIX.246, 2026-10-31): the dock's ground and z-fight are fixed there map-wide, not by an overlay edit here.

Triage 2026-11-07 (map-edit coordinator): another track's: BAKE.5/FIX.246.

## Status 2026-12-23

Checked in the baked data of today: it looks met. deck 21.31, water 20.81; land under the deck cell 20.5 (20.9 at the east root), nowhere within 0.4 of the planks. tests/test_water_verdict.py (dock faults clear/dry). Flicker not looked at. Owed: a picture after the next bake (close on picture).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

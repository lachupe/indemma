---
id: "MAPEDIT.201"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c31076b237f4286ad4be77193c237813"
requested_at: "2026-10-31T12:29:14Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 5271c8d1f0f61ae6 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.201 — i don't this this room description suggests redeye style orc-defiled dressing for the room.

## Request and captured context

```json
{
  "context": {
    "current_room": "736",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "736"
  },
  "created_at": "2026-10-31T12:29:14Z",
  "description": "i don't this this room description suggests redeye style orc-defiled dressing for the room.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c31076b237f4286ad4be77193c237813",
  "rooms": [
    {
      "authored": {
        "centre": [
          54.0,
          -45.0
        ],
        "frame": "space:a-steep-staircase",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:a-steep-staircase",
        "position": [
          54.0,
          -45.0,
          -2.0
        ]
      },
      "key": "mume:3588163",
      "map_id": "736",
      "mmapper_cell": [
        53,
        -42,
        0
      ],
      "name": "Cramped Cubicle"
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

A props fix (the room's dressing reads orc-defiled where the words do not say so): open, not geometry.

Triage 2026-11-07 (map-edit coordinator): another track's: props.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: the room's orc-defiled (Redeye) dressing is read from the place's culture and words by the props track; no hand line.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

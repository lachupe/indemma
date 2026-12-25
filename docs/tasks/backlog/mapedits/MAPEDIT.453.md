---
id: "MAPEDIT.453"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "beecaadc1e5f201f8d54344b437e34ee"
requested_at: "2026-11-01T11:58:05Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.453 — Well, more then one thing - this room states state the water in this rooms "lies undisturbed by the 

## Request and captured context

```json
{
  "context": {
    "current_room": "16463",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "16463"
  },
  "created_at": "2026-11-01T11:58:05Z",
  "description": "Well, more then one thing - this room states state the water in this rooms \"lies undisturbed by the foliage from the deep forest running eastwards\". Where is the forest? Why THIS line leads to a single tree being planted right in the middle of the water? This is completelly broken. Why? Has readings handling change landed?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "beecaadc1e5f201f8d54344b437e34ee",
  "rooms": [
    {
      "authored": {
        "centre": [
          392.0,
          -154.0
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
          392.0,
          -154.0,
          12.1535215377808
        ]
      },
      "key": "fp:c1312d3437c6",
      "map_id": "16463",
      "mmapper_cell": [
        392,
        -154,
        0
      ],
      "name": "Mirrormere"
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

Outcome 2026-11-14 (arch, branch mapedit/older-448-480): the tree in the water is gone on main (the reading "a deep forest to the east" is no prop there, room record of the 2026-11-12 bake); the forest: closed side line mapedit453-mirrormere-east (growth) in data/overlays/sides_hand.json on the east sides of Mirrormere 16462, 16463, 16464 (none has a way east), a wooded east bank with the mountain behind. Decided by Fable, 2026-11-14: a wooded east bank on all three lake rooms (the words put the forest right there eastwards; a bare cliff contradicts them). Drawn after the next bake (sides, no land change). Undo: delete the line. Visual acceptance: pending.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 16463 Mirrormere: the tree in the water is gone, but no forest east of the water; east is cliff and rocks.

Look at: 16463-play-north east side

Pictures:
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.453/16463-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.453/16463-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.453/16463-overview.png
- <storage>/ticket-shots/2026-11-15-0955/MAPEDIT.453/16463-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/older-448-480 gone (2026-12-01); back to the open pool.

## Status 2026-12-23

Checked in the baked data of today: it looks met. side_pieces east of 16462/16463/16464: 6/5/4 trees plus thickets at z 66+, no tree prop in the rooms. guard: none Owed: a picture after the next bake (close on picture m453:16463:eyes:90).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

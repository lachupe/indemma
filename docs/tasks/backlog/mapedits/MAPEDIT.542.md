---
id: "MAPEDIT.542"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d48daaed0285760840e146eb895e31c1"
requested_at: "2026-11-09T22:58:25Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.542 — this is actually a pier

## Request and captured context

```json
{
  "context": {
    "current_room": "99150",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99150"
  },
  "created_at": "2026-11-09T22:58:25Z",
  "description": "this is actually a pier",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d48daaed0285760840e146eb895e31c1",
  "rooms": [
    {
      "authored": {
        "centre": [
          296.0,
          -199.0
        ],
        "frame": "space:ost-in-edhil",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:ost-in-edhil",
        "position": [
          296.0,
          -199.0,
          -2.0
        ]
      },
      "key": "mume:11812692",
      "map_id": "99150",
      "mmapper_cell": [
        296,
        -203,
        0
      ],
      "name": "Receding Pier"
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

## Update 2026-11-13 (ThinkPad worker, tickets from the user walk)

99150 Receding Pier, 2026-11-13: words give five rectangular stone pillars out of the water, a sixth gone, S-shaped landing; drawn 3 round stubs, west and east pillars missing; the neighbouring flat grey strip wanted as a slightly arched elven bridge with water below. Class ticket: FIX.481.

Worker me-1201d, 2026-12-01 (branch mapedit/places-other-1201): no reading gives 99150 a waterfront, and its words describe a ruined pier (five stone pillars out of the water, the planks only imagined): drawing ruined piers' pillars from the words is FIX.481's rule, not a hand edit; left open for FIX.481. The room lies by the open land the land-300 worker edits.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.481 covers it; this place is in its note of 2026-12-21.

## Outcome 2026-12-24: met

Its cause was FIX.481, whose fix is on main (package nb1233 or before, checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

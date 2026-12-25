---
id: "MAPEDIT.772"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "65c2a302a9992a79481d4a787c77c92b"
requested_at: "2026-11-14T18:49:11Z"
implementers: ["4b0ba05b-a3a2-46b7-b932-d955ed75fcac", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "mapedit-772"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.772 — the up / down ledge here is however completelly broken. Part of it is in the upper room, part lies i

## Request and captured context

```json
{
  "context": {
    "current_room": "12353",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12353"
  },
  "created_at": "2026-11-14T18:49:11Z",
  "description": "the up / down ledge here is however completelly broken. Part of it is in the upper room, part lies in this room. Check the code, which adds this ledges or stairs",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "65c2a302a9992a79481d4a787c77c92b",
  "rooms": [
    {
      "authored": {
        "centre": [
          271,
          -171
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          271,
          -171,
          -0.431804358959198
        ]
      },
      "key": "mume:14119973",
      "map_id": "12353",
      "mmapper_cell": [
        271,
        -171,
        0
      ],
      "name": "At the Bottom of the Falls"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:49:43.215Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Block B10 (ways up and down: the way's plate, ledge and what stands over it). heights.json `unmet`: 12353 up to 12354 needs 3.6, got 3.0, why `water` (the water's level holds the floor; the same class as MAPEDIT.405, see FIX.379). Left for the Caves session.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.379 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Cause (read in the baked records and reproduced on the baked land, not seen in a picture): 12353 and 12354 are both water rooms, so the search for floor-level ground found the bed below the surface and left the way's two ends near the room middles; its boulder steps ran 16 units for a climb of 3, part in each room. Change on claude/mapedit-772-2e44e0 @ 7bdc1daac9 (not FIX.379, not FEAT.272, both open and unassigned): a ground way between two water rooms of different reaches, at least 1.2 apart, runs from the waterline to the lip (12353: 4.5 units). Moves six pairs: 12353-12354, 15666-15667, 16426-16444, 16473-16474, 16476-16477, 21857-21858. Needs a bake of step 6w. Views: fall-12353:12353:orbit:180:0.5:40, fall-16476:16476:orbit:180:0.5:40, fall-16426:16426:orbit:180:0.5:40

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commit 33a6618a9b, the climb stands at the fall. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

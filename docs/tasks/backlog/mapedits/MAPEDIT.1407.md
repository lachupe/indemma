---
id: "MAPEDIT.1407"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0c89aa546c17642f42f2c17061a89d3f"
requested_at: "2026-12-08T21:53:33Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1407 — also no opening for exit down

## Request and captured context

```json
{
  "context": {
    "current_room": "118101",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118101"
  },
  "created_at": "2026-12-08T21:53:33Z",
  "description": "also no opening for exit down",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 261308,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 16.3,
      "looking_down_degrees": 34.3,
      "position": [
        3090.23,
        44.64,
        703
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "0c89aa546c17642f42f2c17061a89d3f",
  "rooms": [
    {
      "authored": {
        "centre": [
          220,
          -76
        ],
        "frame": "space:base-of-an-enormous-yew",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          220,
          -76,
          2.28141307830811
        ]
      },
      "key": "mume:5091054",
      "map_id": "118101",
      "mmapper_cell": [
        218,
        -76,
        1
      ],
      "name": "Top of an Enormous Yew"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:53:39.720Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 16.3°, slightly east of north) from a high, oblique angle, tilted about 34° down. The viewed room is 118101, "Top of an Enormous Yew". The camera position doesn't match the room's display position, so the framing is only approximate.

**What is drawn:**
- **Centre:** A large, flat, brown wooden platform (the room floor), shaded darker toward its edges. The player figure stands near its middle.
- **Around the platform:** A dense ring of dark green tree canopy, mostly to the north, east and south, which encloses the floor.
- **North-west edge:** A vertical brown wooden post or trunk rises from the platform's left (west) side. A thinner brown beam runs from its top diagonally toward the upper right (north-east), like a rail or support.
- **Small white arrow-like marker:** Near the platform's right (east) side, around the centre-right of the floor. It may be an exit or direction indicator (guess).
- **Surroundings:** Open dry grass and a forest to the west and south-west, with a dirt track to the north. Marsh, reeds and water fill the north-east.
- **Floor:** No opening, hole, or visible drop is drawn in the platform surface.

**What looks wrong against the request:** The request says there should be no opening for the down exit. The platform floor appears solid and continuous. I can't see a hole there, so the opening itself does not appear to be drawn. The white marker on the east side may be the only exit-related element visible (guess). It is not clear from the picture whether it stands for the down exit.

**Also seen:** The wooden post and beam appear to float above the canopy edge on the north-west side. The canopy overlaps the platform's south-east edge.

**Likely target:** Room 118101, "Top of an Enormous Yew" (current and viewed room). Confidence is moderate: the request mentions the down exit, and this is the only room captured.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1407.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Reconciled 2026-12-18 (Stabilize)

Not started: the user's stop on new tickets 2026-12-18 ("finish the tickets you work on and do not start any new"). Status open, no stage, owner unassigned.

## Status 2026-12-23

Checked in the baked data of today: it looks met. down ladder has opening_off 1.6x1.8, tree support (FIX.1233) Owed: a picture after the next bake (guard: none).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

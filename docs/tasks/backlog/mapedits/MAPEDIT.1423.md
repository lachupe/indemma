---
id: "MAPEDIT.1423"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c3531f2cbf94490ee3c39b1d96f82622"
requested_at: "2026-12-10T21:47:52Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1423 — the way west from the bridge needs to be improved. I would argue we need a 3-way bridge here

## Request and captured context

```json
{
  "context": {
    "current_room": "257",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "257"
  },
  "created_at": "2026-12-10T21:47:52Z",
  "description": "the way west from the bridge needs to be improved. I would argue we need a 3-way bridge here",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 59026,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.3,
      "looking_down_degrees": 53.6,
      "position": [
        588.38,
        26.82,
        671.41
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "c3531f2cbf94490ee3c39b1d96f82622",
  "rooms": [
    {
      "authored": {
        "centre": [
          63,
          -76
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
          63,
          -76,
          1.13791298866272
        ]
      },
      "key": "mume:14772747",
      "map_id": "257",
      "mmapper_cell": [
        63,
        -76,
        0
      ],
      "name": "Bridge before the Grey Havens"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-10T21:48:00.798Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 2.3°, so north is up in the picture), tilted about 54° downward from a height of about 27 units. The player stands on the bridge, in the viewed room 257 "Bridge before the Grey Havens".

**What is drawn:**
- **Ground and bridge:** A long wooden plank bridge runs top to bottom through the centre-right of the view, from north to south. It is made of brown rounded logs with two pale cross-planks, one near the top and one in the lower third. A player figure with a cyan ring stands on the bridge's left (west) side, near the lower-left.
- **West (left of the bridge):** Pale sandy-grey ground and a grey rock slope. A small wooden cross-post stands on the sand. Further left is a grey stone wall with green bushes and grass along a shore.
- **East (right of the bridge):** A dark teal-green water channel fills the lower right. Pale boulders and a grey rock ledge lie on the upper right.
- **North (top of view):** Bare rocky ground with small pale stones, and blue water at the top left.
- **Other:** Bushes and a boulder at the bottom right corner.

**What looks wrong against the request:**
- The request asks to improve the way west from the bridge and build a 3-way bridge. The deck has only two sides. On its west edge, no branch or ramp leaves the bridge. The grey rock slope and sand meet the logs directly, so there is no visible westward exit.
- **Also seen:** A grey rock face and a diagonal slab overlap the bridge's west edge and the ground beneath it. A pale rock jut sits at the bottom-left of the bridge, where the west bank looks broken.

**Likely target:** Room 257 "Bridge before the Grey Havens" (map id 257) is the only captured room, so the request almost certainly refers to it. I am fairly confident (about 80%). The west exit itself is not in the captured context, so I cannot name a neighbouring room or id.

_Read at intake on 2026-12-10 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1423.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: one ticket for all the bridge asks. This record is it: a three-way bridge (257, west way meets the deck; from MAPEDIT.246), ladders down hung at a bridge's side as a rule for every bridge with a down exit (667; from MAPEDIT.1296), a floor for bridge 13669 under 13671 (from MAPEDIT.579). Add to it: review all the bridge models ('We need better ones'): list the installed bridge models, judge them, and file model requests (indemma-request-model) for the missing shapes.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.752 covers it; this place is in its note of 2026-12-21.

## Picture judged 2026-12-23 (House kit)

lhun1423.png (<storage>/topics/feat-633/review-43/claude-1221/pictures-bake2/second/, bake a7fb8319e3): the river stops under the bridge with dry sand up to the sea. The words of 1384 Beneath a Large Bridge hold the river ending there: it "plummets towards the north into darkness" (exit north to 100528), so no river is to be laid over the sand. Missing is the dark opening in the bank it falls into. The bridge's way west to 1122 changes with FEAT.633's Havens branch: judge the three-way bridge after that bake.

## Status 2026-12-23

Checked in the baked data of today: it looks met. three-way arm from FIX.752 (guard bridge_placeholders_smoke); NOT checked: ladders at 667, floor under 13669; model review is open Owed: a picture after the next bake (keep open for the other bridge asks; MODEL for better bridge shapes).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

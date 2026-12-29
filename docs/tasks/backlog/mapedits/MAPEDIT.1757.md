---
id: "MAPEDIT.1757"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6bad4d7b9264c6a1b9f82928134e1a13"
requested_at: "2026-12-29T16:05:42Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
track: "Hardening"
user_word: {"quote": "As for 2 - OK. For now at least.", "day": "2026-12-29", "source": "Hardening session chat, answer to 'Keep good effects only under your portrait?'", "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-29"
---

# MAPEDIT.1757 — shield is not shown in effect on the rigt lower side

## Request and captured context

```json
{
  "context": {
    "current_room": "1969",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1969"
  },
  "created_at": "2026-12-29T16:05:42Z",
  "description": "shield is not shown in effect on the rigt lower side",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 157732,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1327.17,
        14.68,
        824.76
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "6bad4d7b9264c6a1b9f82928134e1a13",
  "rooms": [
    {
      "authored": {
        "centre": [
          109,
          -86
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
          109,
          -86,
          1.24915087223053
        ]
      },
      "key": "mume:7764760",
      "map_id": "1969",
      "mmapper_cell": [
        109,
        -86,
        0
      ],
      "name": "A Dark Grove"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T16:07:33.081Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 0) from high above and to the south, tilted down about 46 degrees with a 40-degree field of view. The viewed room is A Dark Grove (map id 1969), which is also the current room. The player, Agronom, stands at the bottom centre of the view.

**2. What is drawn:**
- **Ground:** Dark grey-green, mossy and rough, with lighter patches. Dark rock cliffs fill the far left and upper right, and the ground fades to dark at the edges.
- **Figures:** Several grizzled werewolves, drawn as dark shaggy shapes with red name labels, mostly north and north-east of the player. Two boars stand west and north-west. Near the centre are thick, yellow-green tangles of vines, with red rings under them marking hostile targets. Red and dark-red fight marks lie on the vines and ground.
- **Player:** Agronom sits at the bottom centre, with a cyan ring drawn on the ground beneath him. That ring is the only shield-like effect in the view.
- **Labels:** Floating red text includes "Lightly and tickles it!" and "Mass of vines". Agronom's health bar and "Fine" status show above him.
- **UI:** A bug-report box at the centre-bottom reads "hield is not shown in effect on the rigt lower side". The screen also shows a "Unable To Quit" tooltip and a shield icon in the action bar.

**3. What looks wrong against the request:**
- The request says the shield is not shown in effect on the lower right. The cyan ring sits at the lower centre, under the player's feet, not on the lower right. Nothing on the lower right side of the player shows a shield effect. Expected: a shield effect on the player's lower-right side, rendered where the shield is in effect.
- Also seen: the vines and mobs overlap heavily, so some labels float away from their bodies.

**4. Likely target:** Room 1969, A Dark Grove, is the viewed room. The piece the request most likely points at is the player's shield effect (Agronom's cyan ring and the shield icon). I am fairly sure about the room, and only moderately sure the ring is the shield effect, since the picture is dim and the placement is hard to read.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1757.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Left as it is on purpose. The question was: keep good effects only under your portrait? A new concept for effects is being talked over with the user (no lasting effects lower right, only notifications).

## Closed by the user, 2026-12-29

> As for 2 - OK. For now at least.

Source: Hardening session chat, answer to 'Keep good effects only under your portrait?'. Recorded by 46f91bd7-5e26-53a3-a65b-c0a9a926bf40.

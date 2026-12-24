---
id: "MAPEDIT.1464"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2aab8d50322e1ec922c4f2756149cfeb"
requested_at: "2026-12-17T21:30:51Z"
follows: "MAPEDIT.1435"
verification: {"visual": "Down exit at 5625 into round stairwell is round"}
topic_plan: "self"
fast_check: "Focused round-stairwell down-opening smoke test"
deep_check: "quick_gate --landing + visual check"
implementers: ["agy-ca702afd"]
landed: "19ba8d97231d 2026-12-20"
visual_proof: {"landed": "19ba8d97231d 2026-12-20", "scope": "ca74bb7baec2fcf9bc7a21b17d2dae271b734cdb5f6a20b647faa54a157646c0", "cameras": ["5625|4828.22:23.77:481.7:65.8:77.3"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1464/0f55259e28e76e876a59e9ef824826e3561f53b6265d4ff32e6d9edfb5f680df-2026-12-24-5625-player.png", "<keep>/finds/after-pictures/MAPEDIT.1464/7a7b897053f029ac9cc8dd693d7acdb52db3fdf98d56c485570910b71fc97a8f-2026-12-24-5625-down.png", "<keep>/finds/after-pictures/MAPEDIT.1464/81d5d7a06613ad72ec1634004005e3b3cb04707da247d1204f5142de3ed2af52-2026-12-24-5625-overview.png"], "condition": "Down exit at 5625 into round stairwell is round", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the exit down at 5625 is now round \u2014 5625-down.png shows the floor opening as a circular stone-rimmed hole leading into the round stairwell with its spiral steps, and 5625-player.png shows the same round opening from the player's view."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1464 — Can we make this exit down round, if it leads into the round stairwell?

## Request and captured context

```json
{
  "context": {
    "current_room": "5625",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5625"
  },
  "created_at": "2026-12-17T21:30:51Z",
  "description": "Can we make this exit down round, if it leads into the round stairwell?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 227974,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 65.8,
      "looking_down_degrees": 77.3,
      "position": [
        4828.22,
        23.77,
        481.7
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "2aab8d50322e1ec922c4f2756149cfeb",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -65
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          328,
          -65,
          1
        ]
      },
      "key": "mume:7764429",
      "map_id": "5625",
      "mmapper_cell": [
        328,
        -64,
        0
      ],
      "name": "In the Bell-tower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T21:30:57.409Z"
  }
}
```

## What the picture shows

**View:** The camera is high and looks down steeply (about 77° below horizontal) on the room, from roughly east-northeast (heading 65.8°, between east and north). The viewed room is 5625, "In the Bell-tower". The player's figure stands near the centre of the floor.

**What is drawn:**
- **Floor:** a large square area of grey-tan flagstones, lit warmly in the middle and darkening toward the edges.
- **Walls:** on all four sides, stone walls with small arched windows. The far (north-east) wall shows a dark recessed doorway with a wooden frame at top right. The lower-left corner has broken wooden planks and debris.
- **Stairwell (north-west of centre, far side):** a pit cut into the floor. Its outer edge is square, with dark stone sides. Inside sits a round stone rim with a dark shaft, and a ring-shaped metal or wooden cover is visible within it.
- **Down-arrow marker:** a small white arrow sits on the floor just below the pit's near corner, at the left of the pit.
- **Props:** a large bronze-coloured urn or cauldron stands east of the pit, right of centre.
- **Figure:** a small hooded figure stands in the middle of the floor, with a cyan selection ring around it.

**What looks wrong against the request:**
- The request asks that the down exit become round, to match the round stairwell. The pit's opening is square-walled, and the round stairwell sits inside it. The down exit's visible shape should be round instead of square.
- The down-arrow marker sits at the pit's rim, not centred on the round stairwell.

**Also seen:**
- The square pit walls look like a box cut into the floor, which overlaps the round shaft.
- The stairs themselves are not visible; the shaft is dark.

**Likely target:** The request most likely points at the down exit of room 5625 ("In the Bell-tower", map id 5625), and the square pit around the round stairwell. I'm fairly confident (about 80%) about the room. The destination room is not in the captured context, so I cannot name it.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Down exit at 5625 into round stairwell renders with a round opening.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1464.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1464/0f55259e28e76e876a59e9ef824826e3561f53b6265d4ff32e6d9edfb5f680df-2026-12-24-5625-player.png
- <keep>/finds/after-pictures/MAPEDIT.1464/7a7b897053f029ac9cc8dd693d7acdb52db3fdf98d56c485570910b71fc97a8f-2026-12-24-5625-down.png
- <keep>/finds/after-pictures/MAPEDIT.1464/81d5d7a06613ad72ec1634004005e3b3cb04707da247d1204f5142de3ed2af52-2026-12-24-5625-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

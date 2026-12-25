---
id: "MAPEDIT.1521"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d048dcfa941db7d2f59e17ccdd1692a6"
requested_at: "2026-12-22T19:23:31Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1521 — This shrub is too primitive

## Request and captured context

```json
{
  "context": {
    "current_room": "106",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106"
  },
  "created_at": "2026-12-22T19:23:31Z",
  "description": "This shrub is too primitive",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 212400,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 96,
      "looking_down_degrees": 27.1,
      "position": [
        273.35,
        17.98,
        290.18
      ]
    },
    "format": "webp",
    "height": 1080,
    "width": 1920
  },
  "request_id": "d048dcfa941db7d2f59e17ccdd1692a6",
  "rooms": [
    {
      "authored": {
        "centre": [
          44,
          -53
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
          44,
          -53,
          2.9127037525177
        ]
      },
      "key": "mume:2396368",
      "map_id": "106",
      "mmapper_cell": [
        44,
        -53,
        0
      ],
      "name": "Rolling Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.3.0",
    "world_key": "",
    "received_at": "2026-12-22T19:23:39.317Z"
  }
}
```

## What the picture shows

**View:** The camera looks east (heading 96°, so slightly south of east) from a height of about 18 units, tilted down about 27°. It views Rolling Trail (map id 106), the room the player stands in.

**What is drawn, relative to the viewed room:**
- **Ground:** Dark olive-green grass covers most of the frame. A lighter, greyish-brown dirt trail runs across the middle distance, roughly left to right, with ruts and a slightly raised edge.
- **Figure:** A player character in brown, orange-trimmed robes stands near the centre-left, on a teal selection ring that marks the viewed room.
- **Tall grass:** Dense tufts fill the foreground and the far left and right edges.
- **Shrubs:** Dark green, low, angular bushes sit on the right-centre (about x 1330–1420, y 440–520 on screen) and in the lower centre (about x 700–1000, y 560–800). They look like flat, crossed leaf planes with hard edges.
- **Background:** Dark, blurred tree and bush silhouettes along the top. No walls, doors, water or buildings are visible.
- **Labels and UI:** The room panel reads "Rolling Trail #106", with exits north, east, south, west, and "Drawn: bushes and tall grasses (tall bushes: generic)". A bug report box holds the text "This shrub is too primitive". The minimap shows the surrounding map.

**What looks wrong against the request:**
- The request says the shrub is too primitive. The shrubs on the right-centre and lower centre are the likely culprits. They use the generic "tall bushes" model, which reads as flat, low-detail planes rather than a shaped shrub. The request does not say what it should be instead.

**Also seen:**
- The room panel says "Missing: mountain range northwest", so the northwest side of the view may lack its expected distant mountain backdrop.

**Likely target:**
- The generic tall-bush shrubs in room 106 (Rolling Trail, map id 106). Confidence is moderate. The shrubs are the obvious match for the request, but it is unclear whether the complaint is about the model's detail or its placement.

_Read at intake on 2026-12-22 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1521.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Second report 2026-12-22

Same shrub, sent a second time (request 0f652eeac1139eb33322ebde56c7d1cf, room 106), verbatim: "This shrub is way too privimite"

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. baked row: bush (living_wood) from "bushes and tall grasses"; data/props/rules.json kind bush picks by seed among plant, rustic_bush_a-f and tevy shrubs; which piece stands at 106 not determined offline. FIX.1544 (three dome bushes out) came after the report; good replacements FEAT.736 Owed: a picture after the next bake (capture shrub:106:orbit:96:0.5:20, name the piece, then drop it from the bush list (rules.json) or model).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

---
id: "MAPEDIT.1414"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cbe71f7d566e806301bc0e909f65c8e5"
requested_at: "2026-12-08T22:06:36Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 a026dcfefc1a1503 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1414 — please, remove this entrance icon. It is ugly

## Request and captured context

```json
{
  "context": {
    "current_room": "2423",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2423"
  },
  "created_at": "2026-12-08T22:06:36Z",
  "description": "please, remove this entrance icon. It is ugly",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 227534,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 359.6,
      "looking_down_degrees": 33.9,
      "position": [
        2172.51,
        13.64,
        690.43
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "cbe71f7d566e806301bc0e909f65c8e5",
  "rooms": [
    {
      "authored": {
        "centre": [
          159,
          -63
        ],
        "frame": "space:hobbitonsquare",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          162,
          -77,
          0.492102593183517
        ]
      },
      "key": "mume:4824327",
      "map_id": "2423",
      "mmapper_cell": [
        159,
        -63,
        0
      ],
      "name": "Hobbiton Village"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T22:06:42.997Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks almost due north (heading 359.6°), tilted about 34° down, at height 13.6 and fairly far back. The viewed room is Hobbiton Village (map id 2423), which the picture supports: the "Hobbiton" label is drawn at the top.

**2. What is drawn:**
- **Centre, near the player:** a small tan, box-like object with a pale green disc on one side, ringed by dark green bushes and a dark earth patch. It sits on the ground and looks like a flat marker rather than a building. This is the most likely entrance icon (a guess).
- **Centre:** a dark figure with a cyan ring under it. This is probably the player's position marker.
- **Centre-top:** a round stone fountain or well with a small signpost beside it.
- **Left:** a long, dark stone-and-wooden fence running north–south along the left side, with a hobbit hole (round door, chimney, grassy roof) at the top-left corner.
- **Top:** a river with a wooden plank bridge in the middle. Round-door cottages stand along the far side.
- **Right:** a large grassy hobbit mound with a stone-walled base, filling the right edge.
- **Foreground:** olive shrubs and tufted grass on pale grey-green ground with wheel-track markings.

**3. What looks wrong against the request:** The request asks to remove "this entrance icon" as it is ugly. The tan block with the green disc and bushes, at the centre of the view, is the thing to remove. Nothing says what it should become, so it should simply be removed. The player marker and the fountain are not the target.

Also seen: the tan block looks like a floating flat slab rather than part of the terrain. Some hedge pieces around it overlap each other.

**4. Likely target:** The tan block with the green disc, centre of the picture, in Hobbiton Village (2423). Confidence is moderate, about 60–70%, because the picture does not label it. No other captured room is involved.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1414.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2224.json):

> Yes, removed. But SOME instance entrance is needed.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the ugly icon is gone (2423-player, 2423-close, 2423-overview), but the user's last 'broken' asks for SOME instance entrance, and no picture shows the new way in as an entrance: from above, 2423-close and 2423-play-north show one tree with its roots at the south end standing in the gap of the low white wall, not readable as an arch to walk through, and no picture looks west at eye height
Missing view: room 2423 Hobbiton Village, eye height facing west at the gap in the low stone wall, showing the living-tree arch (Grown_Arch_Living) as the way into Farthing Lane

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

---
id: "MAPEDIT.1436"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "28f1c68841bbe01cc83ced89227e9715"
requested_at: "2026-12-11T12:21:06Z"
landed: "f9544b372113 2026-12-12"
asked_user: "2026-12-16 f9544b372113 cc8e1531fe4e114c the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1436 — floot tiles?

## Request and captured context

```json
{
  "context": {
    "current_room": "119746",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119746"
  },
  "created_at": "2026-12-11T12:21:06Z",
  "description": "floot tiles?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 24158,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 222.6,
      "looking_down_degrees": 39.2,
      "position": [
        4869.76,
        7.65,
        486.73
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "28f1c68841bbe01cc83ced89227e9715",
  "rooms": [
    {
      "authored": {
        "centre": [
          330,
          -66
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          330,
          -66,
          0
        ]
      },
      "key": "mume:10014878",
      "map_id": "119746",
      "mmapper_cell": [
        330,
        -66,
        0
      ],
      "name": "By the Dark Altar"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T12:21:12.446Z"
  }
}
```

## What the picture shows

**View:** The camera is at about height 7.7, looking down about 39° toward heading 222.6°, which is southwest. Near the bottom of the picture is the near side; the top is the far side, southwest. The player stands in the viewed room, By the Dark Altar (map id 119746), and is centred in the lower middle of the frame.

**What is drawn:**
- **Ground:** A large floor of mottled, cloudy grey-brown texture. It shows no tile joints or pattern across most of the room.
- **Player:** A figure with orange hair and a brown coat stands on a cyan selection ring near the bottom centre.
- **Block:** A tan wooden box or altar-like block sits on the floor in the upper centre, just beyond the player.
- **Pillars:** A short stone pillar stands at the far top centre. A tall carved pillar stands at the right, nearer the camera.
- **Walls:** Brick walls run along the far top edge and the far left. A pale stone block wall is at the top centre behind the short pillar. The far right wall is brick with a rounded coping.
- **Stairs:** At the bottom right, pale stone steps are drawn semi-transparent, and they overlap the ground.
- **Label:** A yellow "S" floats at the bottom right, beside the steps.

**What looks wrong against the request ("floot tiles?"):** The request appears to ask about the floor tiles. The floor of 119746 is one smooth mottled texture with no tile pattern, while the stairs at bottom right show a tiled, brick-like pattern. The floor should probably be tiled to match, but the request's exact wording is short, so this is a guess.

**Also seen:** The stairs at bottom right look ghosted and partly transparent, and they seem to merge into the floor. The "S" label marks a south exit or stair direction. Nothing else looks floating or sunken.

**Likely target:** Room 119746, By the Dark Altar. I am fairly confident (about 80%) this is the room meant, since it is the only captured room and is the viewed room. The floor texture is the probable piece in question, with moderate confidence.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1436.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Handoff

Branch temple/job-d-small (2026-12-11): two causes, both fixed at the source, waiting for the coordinator's one bake.
(1) 119746 baked as natural MOUNTAINS ground (PlaceFloor's name guess; its built-space rescue counts only house/tower/keep
spaces, the instance is a cave space), so no laid floor took the hand's look: a room whose materials name a floor look now
stands on that laid floor in any space (RoomLook.laid_floors, PlaceFloor.natural_terrain, its Python twin). (2) the hand's
looks were keyed under "mannish" while 5620/5617/5616 bake "numenorean": a named look (temple, temple_panels, ruby, homes,
shrine, market) now draws for any people (CultureFloors.NAMED). Notes: <storage>/temple-deep-1211/job-d-notes.md.

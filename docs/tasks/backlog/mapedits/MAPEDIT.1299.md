---
id: "MAPEDIT.1299"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a2e3d760c31e43505529a688ada343f3"
requested_at: "2026-11-28T11:36:38Z"
covered_by: "FIX.794"
landed: "d85ed13fc05e 2026-12-21"
asked_user: "2026-12-24 d85ed13fc05e 4f768ecc18d28453 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1299 — well, this is an instance with two entrances, but right now it looks iglz. replace it with ONE icon,

## Request and captured context

```json
{
  "context": {
    "current_room": "11794",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11794"
  },
  "created_at": "2026-11-28T11:36:38Z",
  "description": "well, this is an instance with two entrances, but right now it looks iglz. replace it with ONE icon, which depicts the layout inside",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 217676,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 20.9,
      "looking_down_degrees": 26.6,
      "position": [
        3488.41,
        23.38,
        2374.65
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "a2e3d760c31e43505529a688ada343f3",
  "rooms": [
    {
      "authored": {
        "centre": [
          245,
          -181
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
          245,
          -181,
          0.421938687562943
        ]
      },
      "key": "mume:12454714",
      "map_id": "11794",
      "mmapper_cell": [
        245,
        -181,
        0
      ],
      "name": "Brushy Grassland"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:36:49.430Z"
  }
}
```

## What the picture shows

1. **View:** The camera is at about height 23 and looks north-northeast (heading 20.9°), tilted down 26.6° over the river. The viewed room is Brushy Grassland (11794), but the camera position does not map clearly onto that room's cell, so the match is a guess.

2. **What is drawn:**
   - **North/far:** A dark teal river runs from the upper left toward the centre, with "Tharbad" labelled on the far bank. Small white down-arrows float on the water.
   - **West/left:** A grey cliff with bushes, and a grey mist patch at the left edge.
   - **Centre/near:** A sandy-grey peninsula of bare ground with reed clumps, scrub and boulders at the water's edge. A dark stone post and a small brown figure with a green ring stand near the middle. The label "The Greyflood" sits on the ground to the right.
   - **East/right:** Two wooden buildings. The nearer one is a weathered hut with a light brown thatched roof, open sides and posts. Beside it is a larger box building with a dark red-brown pitched roof and dark walls. Pale green grass and a dirt road lie beyond.
   - **Near right corner:** A dark grey upright slab, possibly a stone or marker.

3. **What looks wrong against the request:** The request asks for one icon showing the instance's inside layout, replacing the current icon. The picture shows only outdoor terrain, water and two buildings, with no interior layout visible. The word "iglz" is unclear, so I cannot tell which part of the display the player dislikes.
   - **Also seen:** The white arrows over the water look like exit or overlay markers floating in mid-air. The dark grey slab at the bottom right may be a stray prop.

4. **Likely target:** The two buildings on the right are the most likely pieces the request points at, since they are the only structures and might be the two entrances. I am not sure of this, roughly 40% confident. The room Brushy Grassland (11794) is the only captured room, so it is the room in question.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Work 2026-11-28 (Cities Icons session, branch feat/minhiriath-cabin-trunk)

The two house icons replaced by one gem.swanfleet-cabin, 8 m (a quarter of the two rooms, the user) on the 11794/11473 border: lawn with flowers, fence and reeds west, houses_small_cabin at 0.6 east with its hidden door to 11473; spec hand_mapedit.1299_swanfleet_cabin.json sets the second house portal look none. ADR 0158. Fallback if too small: 1/3 (10.7 m).

## Verdict on the s1128m pictures (2026-11-29, Cities Icons; storage/tmp/shots-s1128m/cities)

PASS, to the user. One cabin icon on both sides: cities/11794-eyes90 a single thatched cabin, cities/11473-eyes270 the same cabin with its door; no second building.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Not in the middle and the house does not have exit from the west. THere is a wall

## Root cause (2026-12-02)

Covered by FIX.794 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1299.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows whether the one cabin stands in the middle between the two rooms (the user's last 'broken': 'Not in the middle'); room 11473 is in no picture, 11794-side-west looks away from the cabin and shows no building, and the dark arched slab on the cabin's west face (11794-player, 11794-play-west) is seen only from high above, not as a usable west exit at eye height
Missing view: the cabin on the 11794/11473 border: eye height from 11794 toward the cabin's west face (its door), and from 11473 toward west, both showing where the cabin stands between the two rooms

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

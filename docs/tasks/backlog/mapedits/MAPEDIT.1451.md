---
id: "MAPEDIT.1451"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f3cd617b3b3130d6b782429bac98fb50"
requested_at: "2026-12-16T16:50:00Z"
verification: {"visual": "Room 1940 and room up re-laid out cleanly"}
topic_plan: "self"
fast_check: "place_by_hand.py check + test_specs_apply"
deep_check: "quick_gate --landing + bake + visual check"
implementers: ["Mapedits", "Mapedits batch processing", "agy-ca702afd", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "b38fc745f364 2026-12-22"
review: {"reviewer": "bake1300-two-heights-review", "model": "opus", "day": "2026-12-22", "sha": "b38fc745f364", "verdict": "land", "check": ["test_house_waves.py", "test_mouth_off_line.py"], "remaining": "Pictures after the bake at 1940 and 3233, 3248, 17330 and the rooms named in the layout note", "source": "arch: storage/mapedit-batch/1221/bake1300-fix/REVIEW.md", "topic": {}, "recorded_by": "c6c9811a-82aa-45a9-bad3-5069b77dd55f", "landed": "b38fc745f364 2026-12-22"}
visual_proof: {"landed": "b38fc745f364 2026-12-22", "scope": "1f98240caca2c8a1393acd5d381a9ba9d96dbee325f16b133c38c61b78170cb3", "cameras": ["1940|2743.74:58.88:671.38:352.7:57.9"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1451/a688e66c81c768cf46a6a8444edae37aa89130e3404b875696294be4ec34998d-2026-12-24-1940-player.png", "<keep>/finds/after-pictures/MAPEDIT.1451/5c993a23dd9de7bdadf5f60cefa8850e2ad8cfea0db71a25c54a69df45b8a1e6-2026-12-24-1940-side-south.png", "<keep>/finds/after-pictures/MAPEDIT.1451/3a7e8f2db81faa7c8ad8becf4b572e4985c6f8c8868397352131b196e068c47e-2026-12-24-1940-up.png", "<keep>/finds/after-pictures/MAPEDIT.1451/9725945d3d282e424bfd93cb1f95a5feebaed052dfdc8d3404102474fbe5b3d9-2026-12-24-1940-overview.png"], "condition": "Room 1940 and room up re-laid out cleanly", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the room up (3233, On Top of a Sloping Bank) stands directly south (1S) of room 1940 across the road, and the moved Old Forest/Barrow-downs block is re-laid out south of the Old East Road with hills, paths and woods in place."}
asked_user: "2026-12-24 b38fc745f364 4a0321a6ea391109 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1451 — the room up is literally 1S of this room. Try to re-layout

## Request and captured context

```json
{
  "context": {
    "current_room": "1940",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1940"
  },
  "created_at": "2026-12-16T16:50:00Z",
  "description": "the room up is literally 1S of this room. Try to re-layout",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 78862,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 352.7,
      "looking_down_degrees": 57.9,
      "position": [
        2743.74,
        58.88,
        671.38
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "f3cd617b3b3130d6b782429bac98fb50",
  "rooms": [
    {
      "authored": {
        "centre": [
          197,
          -75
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
          197,
          -75,
          0.0203804355114698
        ]
      },
      "key": "mume:6647893",
      "map_id": "1940",
      "mmapper_cell": [
        197,
        -75,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-16T16:50:07.097Z"
  }
}
```

## What the picture shows

**View:** Camera high above the ground, looking steeply down (about 58° below horizontal) with heading about 353°, so the view runs roughly north. The viewed room is Old East Road (map id 1940). The picture does not clearly show which room the player stands in.

**What is drawn:**
- **Ground:** Pale green grass fills the upper (north) and right (east) areas. A broad tan dirt road runs east-west across the middle and lower part of the view, with dark ruts or track marks.
- **Centre:** A brown, wedge-shaped block with a grey rounded boulder on its top sits in the middle of the view. It may be a raised platform, stair or building, but the height is unclear from above.
- **East of centre:** A long orange-brown strip runs from the block toward the east, ending at a tree cluster. It looks like a bridge, wall or path, not clearly a room exit.
- **Grey stone pieces:** Small grey stone fragments sit near the block's east end and along the north-west.
- **Trees:** Dense dark-green and olive trees line the south (bottom), the east (right) and parts of the west (left). A small reddish-roofed building is in the top-left corner.
- **Other:** A thin tan line runs diagonally from the block's south-east corner to the south-west. A small red cross marker sits left of centre.

**What looks wrong against the request:** The request says the room "up" is one south of this room, and asks for a re-layout. Only room 1940 is captured, so the up-room is not in the context and I cannot see where it would sit. The centre block may be the up-room's stair or platform, but that is a guess. Also seen: the tree masses overlap the road and the block's edges, and the orange strip has no clear room join.

**Likely target:** Old East Road (1940), with moderate confidence. The request is probably about the up-room placement relative to this room's centre block, but the up-room id is unknown.

_Read at intake on 2026-12-16 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Room 1940 and the room up (1S) are re-laid out cleanly via place_by_hand.py.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1451.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Question for the user

- Room 3233 (up from 1940) is in the 312-room Old Forest / Barrow-downs block; shifting even its 21-room sub-component (+23,+27) clashes with 7 world rooms (1944 Old East Road + 6 Old Forest maze rooms), and moving fewer rooms violates hand_exits_meet. Should we re-instance 3233's block or shrink/fold it into a regional re-layout?

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1384 ("Pot-holes" in a road's words are read as a hole in the ground).

## The user's answer 2026-12-21

Asked whether to move the whole 231-room Barrow-downs block by (+23,+27), so that 3233 (up from 1940) lies one cell south of 1940: "YES, its not easy, but it DOES fit. it's more about the forest rooms, random rooms that do not quite fit. The main land should be possible to place. May be the forest rooms that are not tightly connected should be shifted a bit." So: move the block, and where it clashes shift the loosely connected Old Forest rooms, not the main land. Its own job. Known: 14 cell clashes; heights not checked.

## Layout chosen 2026-12-22 (map-edit session)

The block fits; 3233 comes to (197,-76), one cell south of 1940. Of two layouts the one that keeps the main land whole is taken: 253 rooms, the forest side moves by (+23,+27), the 94 rooms of the downs as one piece by (+22,+29), one cell west and two north of that. No hill is shrunk and The Cave by the Spring keeps its entrance. The plain (+23,+27) for all would shrink three hills and two Greenway rooms and lose that entrance (FEAT.212). 19 loosely connected Old Forest rooms are shifted 1 to 3 cells or grown; 3239 and 3240 share one cell because Old East Road 1944 lies there; the footpath 3256 to 3263 slides 1 to 2 cells east. Checked twice offline: no overlap, no level exit that met is parted, four more meet, the Withywindle keeps every river exit. Not checked: heights and water, which only the bake lays, and whether the landscape around the new place suits the downs, because a hand move does not move the landscape anchors (FIX.303). Look after the bake at 1940 and 3233, 3239 and 3240, 17394 and the cave, 17501, 17330, 3256 to 3263, 118062 and 17375, and the empty old place. It goes into the map-edit package of 2026-12-21 as its own last commit. Undo: drop the lines of its spec; the two entrances get their old place back.

## Independent review 2026-12-22 · b38fc745f364 · bake1300-two-heights-review

- reviewer: bake1300-two-heights-review
- model: opus
- day: 2026-12-22
- sha: b38fc745f364
- verdict: land
- check: test_house_waves.py, test_mouth_off_line.py
- remaining: Pictures after the bake at 1940 and 3233, 3248, 17330 and the rooms named in the layout note
- source: arch: storage/mapedit-batch/1221/bake1300-fix/REVIEW.md
- recorded_by: c6c9811a-82aa-45a9-bad3-5069b77dd55f

## Bake 2026-12-22, two repairs

Step 7y stopped on 3248: 17330 Inside of an Ancient Tree kept its map cell when its house moved and lay on the hilltop. fix/bake1300-two-heights-1222 @ b38fc745f3: a house's inside rooms follow its moved front room (17330, 17336, 3304), and a cave mouth's face is judged on the stored land (118049 south). Land check green on step 5's output. Left, found by the review: solve_stage.py takes main_body() before held() moves the rooms, so 17336 and 3304 get no solved floor of their own; their front rooms 3273 and 3275 stand at 6.20 and 5.70. Look at both houses in the pictures.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1451/a688e66c81c768cf46a6a8444edae37aa89130e3404b875696294be4ec34998d-2026-12-24-1940-player.png
- <keep>/finds/after-pictures/MAPEDIT.1451/5c993a23dd9de7bdadf5f60cefa8850e2ad8cfea0db71a25c54a69df45b8a1e6-2026-12-24-1940-side-south.png
- <keep>/finds/after-pictures/MAPEDIT.1451/3a7e8f2db81faa7c8ad8becf4b572e4985c6f8c8868397352131b196e068c47e-2026-12-24-1940-up.png
- <keep>/finds/after-pictures/MAPEDIT.1451/9725945d3d282e424bfd93cb1f95a5feebaed052dfdc8d3404102474fbe5b3d9-2026-12-24-1940-overview.png

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

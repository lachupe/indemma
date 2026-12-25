---
id: "MAPEDIT.1449"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fc62b0b90fd0661dd20896a57ca833ab"
requested_at: "2026-12-12T10:36:37Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits", "fbe85791-e9c8-4068-b274-8c96a6170361", "me-1449-camp"]
landed: "65474de0b2ad 2026-12-24"
landed_work: "65474de0b2ad"
review: {"reviewer": "wave 3 reviewer (fresh read-only agent)", "model": "Sonnet 5.6", "day": "2026-12-24", "sha": "65474de0b2ad", "verdict": "land", "check": ["test_camp_way.py"], "remaining": "Picture of 1581 north after the bake; the user's word on a men's camp model at an elven camp.", "source": "<storage>/mapedit-batch/1223/reports/review-wave3.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "65474de0b2ad 2026-12-24"}
asked_user: "2026-12-24 65474de0b2ad ab458290c6b7181d the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1449 — Not sure if duplicate - the village to the north is missing, no icon, no entrance

## Request and captured context

```json
{
  "context": {
    "current_room": "1581",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1581"
  },
  "created_at": "2026-12-12T10:36:37Z",
  "description": "Not sure if duplicate - the village to the north is missing, no icon, no entrance",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 188290,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 355.4,
      "looking_down_degrees": 32.8,
      "position": [
        1182.45,
        123.77,
        961.25
      ]
    },
    "format": "webp",
    "height": 1080,
    "width": 1920
  },
  "request_id": "fc62b0b90fd0661dd20896a57ca833ab",
  "rooms": [
    {
      "authored": {
        "centre": [
          99,
          -84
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
          99,
          -84,
          1.4427649974823
        ]
      },
      "key": "mume:1496424",
      "map_id": "1581",
      "mmapper_cell": [
        99,
        -84,
        0
      ],
      "name": "Entrance to the Elven Hunting Camp"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.2.0",
    "world_key": "",
    "received_at": "2026-12-12T10:36:43.564Z"
  }
}
```

## What the picture shows

**View:** Camera at about (1182, 124, 961), heading 355° (almost due north), tilted 33° down, 40° field of view. It is high above rolling grassland. The viewed room is 1581, "Entrance to the Elven Hunting Camp", at display (99, -84). That is roughly 1000 units north-west of the camera, so it is probably in the upper-left or middle distance, but the picture shows no label or marker that confirms this.

**What is drawn:**
- **Ground:** Mostly green grass, with pale tan patches (dry ground) to the left-centre and right. Grey-brown hills and mountains fill the top-left and top edge.
- **Walls:** A dark stone wall runs from the left edge (around y 480) up and right toward the top centre, with a hedge line along it. Near the centre, a short dark wall stub stands at about (925, 645).
- **Track:** A dirt road comes from the left and turns north at about x 950, running up to a small figure or marker at about (958, 618). A pale fence line sits just above that point, at about (910–1010, 605).
- **Props and buildings:** A thatched hut at the far left (about 60, 655). A small white structure on the far hill (about 695, 85). A dark green tree clump at top-right (about 1140, 140). Tree lines run along the middle and bottom.
- **Labels or icons:** None visible.

**What looks wrong against the request:**
- The request says the village to the north is missing, with no icon and no entrance. The northern area in the picture is open grass with a wall and hedge, and no village outline, icon or gate can be seen. The only possible settlement is the small white structure on the far hill.
- Also seen: the dark wall stub near (925, 645) ends abruptly beside the track, which could be a wall gap or a missing entrance piece.

**Likely target:** Room 1581 and its north-side area, most likely the entrance connection (medium confidence). I cannot confirm from the picture whether the duplicate concern relates to any other room.

_Read at intake on 2026-12-12 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1449.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

One part belongs to FIX.1302; see its note of 2026-12-21.

## Status 2026-12-23

Looked into today; it waits on a model: an elven village icon. way north has the large tent and fences; village icon not installed

## Model question 2026-12-24

The user, asked about a new model here: "Align with house kit session". Not ordered; the question is with House kit (board, 2026-12-24).

## House kit 2026-12-24

Not House kit's. First compose the camp from installed tents, fence and fire (Mapedits, next batch); a model only if that fails.

## Independent review 2026-12-24 · 65474de0b2ad · wave 3 reviewer (fresh read-only agent)

- reviewer: wave 3 reviewer (fresh read-only agent)
- model: Sonnet 5.6
- day: 2026-12-24
- sha: 65474de0b2ad
- verdict: land
- check: test_camp_way.py
- remaining: Picture of 1581 north after the bake; the user's word on a men's camp model at an elven camp.
- source: <storage>/mapedit-batch/1223/reports/review-wave3.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

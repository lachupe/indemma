---
id: "MAPEDIT.1533"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "566b1970ce34d629fbebe7853d9d3b7c"
requested_at: "2026-12-25T00:12:29Z"
follows: "MAPEDIT.1477, MAPEDIT.345"
track: "House kit"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "affected geometry tests"
deep_check: "bake and view of the miniature"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "945cc9a8-eb81-5f35-9327-70f9596533ec", "Ten map edits 1227"]
landed: "ac86521215fd 2026-12-27"
landed_work: "ac86521215fd"
review: {"reviewer": "independent Sonnet review, second pass", "model": "claude-sonnet-5-5", "day": "2026-12-27", "sha": "ac86521215", "verdict": "land", "check": ["test_bree_small.py"], "source": "<storage>/mapedits-1227/ten/review-3.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80", "landed": "ac86521215fd 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1533 — We can keep it this way, but the dike is HUGE on this miniature and the north side, i.e. the hill is

## Request and captured context

```json
{
  "context": {
    "current_room": "117097",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117097"
  },
  "created_at": "2026-12-25T00:12:29Z",
  "description": "We can keep it this way, but the dike is HUGE on this miniature and the north side, i.e. the hill is not connected as it should be",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 202646,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 29.4,
      "looking_down_degrees": 42.7,
      "position": [
        2980.38,
        22.38,
        704.52
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "566b1970ce34d629fbebe7853d9d3b7c",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
          -78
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
          212,
          -78,
          1.06233012676239
        ]
      },
      "key": "mume:9090033",
      "map_id": "117097",
      "mmapper_cell": [
        212,
        -78,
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
    "received_at": "2026-12-25T00:12:41.342Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-east of the village and looks north-west (heading 29.4°, close to north-east on the map). It is high, looking down about 43°. The viewed and current room is Old East Road (map id 117097), but the view centres on the walled village of Bree, so the player is probably not standing in the frame's centre room.

**What is drawn:**
- **North (far, top of the view):** a tall, steep grey-brown rock or earth bank rises behind a row of hedges. It reads as a sloped wall and ends at a seam where the upper ground begins.
- **Centre:** a raised green plateau holds the village of Bree, with brown-roofed houses, dark dirt lanes, and a label "Bree" drawn above the houses.
- **Plateau edge:** a continuous ring of dark green bushes and hedges runs around the grass.
- **West (left):** a grey stone gate tower stands outside the plateau, beside a pale dirt road.
- **East (right):** a grey-brown stone block or bridge-like structure sits at the edge, and a pale road runs diagonally across the scene.
- **Ground below:** dark grey rock slopes surround the lower sides of the plateau.

**What looks wrong against the request:**
- The request says the north side, the hill, is not connected as it should be. In the picture, the north bank looks like a separate sloped wall that meets the plateau with a visible seam, not a continuous hill. This is my reading of the image, so treat it as a likely reading rather than certain.
- The request also says the dike is "HUGE" on this miniature. The north bank and the hedges around the plateau look very large compared with the village houses. I cannot measure this from the picture.
- Also seen: the grey rock slopes on the lower edges appear to be separate pieces, and the top-left area has a pale road crossing the bank.

**Likely target:** Old East Road (117097) is the only captured room, and the request most likely points at the north terrain bordering Bree (the viewed room's surroundings). Confidence is moderate, because the context captures only this one room.

_Read at intake on 2026-12-25 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Bree's small form seen from 117097 (the ticket's own camera) shows a shallow earth ditch just outside the hedge, at the houses' scale, only where the real dike runs: west (whole where the Road crosses), south and east (bridged); none on the north along the hill. Measured: the real dike (depth 3.6, top width about 16) at the form's scale 0.025 is 0.09 deep (0.13 with the form's 1.4 steepening) and 0.40 wide; the form had 2.2 deep (24 times) on all four sides. Cause: the gem row's own `ditch` (gem.bree in data/overlays/gems_hand.json), not the land edge; now side west, south, east, depth 0.13.
- North: the ground runs from the last houses up into Bree-hill with no ditch, gap or wall (rooms 117070, 117066, 117986 from outside). Other towns' forms: only gem.bree is a settlement form; no other gem row carries a ditch on a form.
- The rule is the row's, not a Bree patch: a form's ditch follows its space's earthworks sides and the houses' scale. Needs the bake (the gem row's ditch changes the baked bed and surface row).
- Lórien's small form is redrawn on another branch; left out.

Capture rooms: 117097, 117063, 117068, 117070, 117066, 117986

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1533.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## House kit 2026-12-25

Assigned to House kit. In work on feat/city-miniatures-1224.

## Decision 2026-12-25: the hillside town

The user, 2026-12-25, asked "shall I build Bree's icon as the hillside town, with houses climbing the hill and a shallow half-circle dike?": "Yes!" Brief: storage/topics/feat-633/review-43/claude-1221/city-icons-1225/bree-build-brief.md. No bridge on the east side; the west gatehouse stays.

## Note 2026-12-25

Checked 2026-12-25: both asks (smaller dike, north side joined to the hill) are already in the open branches feat/city-miniatures-1224 @ b9b4c7ec58 (ditch west/south/east only, 0.13 deep) and feat/bree-small-from-town-1225; needs their landing and a bake. The 25 Dec decision removed the east bridge, so the acceptance line 'east (bridged)' is out of date.

## Checked again, 2026-12-26

integration/seven-towns-1226 @ a2f00178f5 holds both asks in gem.bree: ditch 0.13 deep (2.2 on main) on west, south and east only, and the hedge open on the north where the model's ground climbs into Bree-hill. Needs that branch's landing and its bake; not yet seen in the game.

## Picture check 2026-12-27, main e741f3eda2 (nb3 bake)

o117097: the huge dike is gone. NOT met on the north: the model's ground ends there in a straight cut slab not joined to the hill, and three houses stand off it on the grass. Pictures: <storage>/rented/results/main-1227-192236-1599902/.

## Independent review 2026-12-27 · cc969d5625 · independent Sonnet review

- reviewer: independent Sonnet review
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: cc969d5625
- verdict: land
- check: test_bree_small.py
- source: <storage>/mapedits-1227/ten/review-1533-1565.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

## Independent review 2026-12-27 · ac86521215 · independent Sonnet review, second pass

- reviewer: independent Sonnet review, second pass
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: ac86521215
- verdict: land
- check: test_bree_small.py
- source: <storage>/mapedits-1227/ten/review-3.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

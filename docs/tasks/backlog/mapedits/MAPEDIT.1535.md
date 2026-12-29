---
id: "MAPEDIT.1535"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "565685b0ad130ee7c63cc5f6d4a410df"
requested_at: "2026-12-25T00:23:55Z"
verification: {"visual": "The rock door stands in the cliff on the east side of 15279 and nothing else in the room changed"}
topic_plan: "self"
fast_check: "tests/test_edges_portals.py"
deep_check: "user looks at the landed bake"
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec"]
review: {"reviewer": "verify-reviewer-1225", "model": "sonnet", "day": "2026-12-25", "sha": "b290d4af3e", "verdict": "land", "check": ["test_edges_portals.py"], "remaining": "bake; pictures 15279 east, 8896 north", "source": "<storage>/verify-queue/review-mapedit-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
user_word: {"quote": "Waiting on you: may 530, 1132 and 1535 be closed? Yes", "day": "2026-12-29", "source": "chat with the session Ten map edits 1227", "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
closed: "2026-12-29"
---

# MAPEDIT.1535 — Entrance to the east is still missing

## Request and captured context

```json
{
  "context": {
    "current_room": "15279",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15279"
  },
  "created_at": "2026-12-25T00:23:55Z",
  "description": "Entrance to the east is still missing",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 201082,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 69.9,
      "looking_down_degrees": 9.7,
      "position": [
        5589.31,
        124.58,
        1849.79
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "565685b0ad130ee7c63cc5f6d4a410df",
  "rooms": [
    {
      "authored": {
        "centre": [
          377,
          -150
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
          377,
          -150,
          25.8695659637451
        ]
      },
      "key": "mume:16490480",
      "map_id": "15279",
      "mmapper_cell": [
        377,
        -150,
        0
      ],
      "name": "Mountain Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-25T00:24:02.058Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-west of the room and looks roughly east-north-east (heading 69.9°, between north and east, so east is toward the right of the view). It is slightly looking down (9.7°) from a low-to-middle height. The viewed and current room is Mountain Trail (map id 15279). The player figure stands in the middle of the room.

**What is drawn:**
- **Ground:** Pale snow-covered trail in the centre and foreground, with brownish rock and sparse grass patches toward the edges.
- **Far side (north, ahead):** A tall brown rock wall fills the upper half of the picture, with white snow streaks.
- **Right side (east):** A large sloped brown rock face and boulders fill the right edge and right middle. This is where the east exit should be.
- **Left side (west):** Rock pillars and boulders stand along the left, and a grey-brown slope rises behind them.
- **Props:** Several grey boulders and rock spires are scattered on the trail. A "Boulder" label box is open on the right, showing a hovered boulder.
- **Labels:** "Mirkwood", "The Anduin", "Lothlorien" and "Dol Guldur" float over the map area as region labels.
- **Minimap (top right):** The player marker sits at the "Entrance" area of the map.

**What looks wrong against the request:**
- The request says the entrance to the east is still missing. The room's description and drawn-element list say the east side has a door, a cave mouth and a rockdoor, but the 3D view shows solid rock face and cliff slope on the east side. The east opening is drawn as rock, not as a doorway or cave mouth. It should be an opening or cave entrance in the east wall.

**Also seen:**
- The east edge of the trail meets the rock slope with no visible opening.
- The rock slope on the right looks like it may overlap the east wall.

**Likely target:** Mountain Trail (15279), east exit, with the drawn "door", "cave mouth east" and "rockdoor" pieces. I am fairly sure (about 75%) because the room text, exits and drawn-element list all point at the east side, but the picture does not show the opening clearly.

_Read at intake on 2026-12-25 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Mountain Trail (15279) shows the half size rock door in the cliff on its east side, from the trail.
- The door is drawn by the game's own door owner, since no entrance model stands at that way.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1535.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Cause and fix 2026-12-25

The half size rock door was laid in the cliff, but the side row named drawer model:space:the-old-orc-caves: the portal still named entrance model cave_door although the hand's look none stands no model, so nothing drew the door on 15279's face. portal_of now names no entrance model for such a way (bake and found mirror). Wakes bake step 3 and its downstream (7s among them). Changes: edges.json.gz portal and side rows of 15279:east and 8896:north (the razed village's secret door, covered, now drawn by WayObject too); every other row equal. Unproven until a landing bake; ticket stays open for that look.

## Independent review 2026-12-25 · b290d4af3e · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: b290d4af3e
- verdict: land
- check: test_edges_portals.py
- remaining: bake; pictures 15279 east, 8896 north
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Baked 2026-12-25

The fix b290d4af3e is in main and in the bake f93076ff4d: the row 15279:east|15280:west has its drawer (way_object, rock door) and is not covered. Not yet seen in a picture: 15279:side:east.

## Picture 2026-12-26

Seen on main 7f443584cd: a rock door in a stone frame stands in the cliff on the east side of 15279. <storage>/ticket-shots/mapedits-1226/east-door.png, east-wide.png; 8896 north: secret.png.

## Picture 2026-12-27

Seen on main 7f21d64c93, rented run main-1226-235323-2308803, pictures <storage>/ticket-shots/mapedits-1227/: east-1535.png, east-1535-wide.png: the rock door in its stone frame stands in the cliff on the east side of 15279, seen from the trail.

## Review 2026-12-27

Reviewed as landed (<storage>/topics/mapedits-1226/review-landed-1227.md): the door the user asked for stands in the cliff. Still to close: a landed commit naming this ticket and the formal picture check. The gate at 8896 north is FIX.1981.

## Side question settled 2026-12-27

The gate at 8896 north (FIX.1981) is right: it is the one map exit's own gate, not a second entrance.

## Closed by the user, 2026-12-29

> Waiting on you: may 530, 1132 and 1535 be closed? Yes

Source: chat with the session Ten map edits 1227. Recorded by 7c9c9544-631c-59f0-8b4a-404938212f80.

---
id: "MAPEDIT.1324"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3b16411b46e12b2fc15fa8e4a76effad"
requested_at: "2026-12-01T22:40:04Z"
implementers: ["426e9bd6-253d-46f2-a8c4-108215e52207", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits", "db435289-2b2c-4487-84a3-18a69660c81f", "mapedit-1324", "me-793-walls"]
landed: "fc4958d1341c 2026-12-24"
landed_work: "fc4958d1341c"
review: {"reviewer": "wave 2b reviewer (read-only agent, wrote none of the code)", "model": "Opus 5.6", "day": "2026-12-24", "sha": "b9a8766d3c", "verdict": "land", "check": ["test_side_small.py"], "remaining": "Its one finding, four doubled sides (106628 E, 111354 W, 115363 E, 14674 E), is met in fc4958d134, read by the lead; no other side changes against b9a8766d3c. Pictures after the bake.", "source": "<storage>/mapedit-batch/1223/reports/review-wave2b.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "fc4958d1341c 2026-12-24"}
asked_user: "2026-12-24 fc4958d1341c 80739843ab22c33c the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1324 — Still no walls covering space left and right from this entrance into the cave

## Request and captured context

```json
{
  "context": {
    "current_room": "13420",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13420"
  },
  "created_at": "2026-12-01T22:40:04Z",
  "description": "Still no walls covering space left and right from this entrance into the cave",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 206612,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 4,
      "looking_down_degrees": 45.1,
      "position": [
        4910.06,
        39.74,
        2140.65
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "3b16411b46e12b2fc15fa8e4a76effad",
  "rooms": [
    {
      "authored": {
        "centre": [
          333,
          -167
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
          333,
          -167,
          2.38960599899292
        ]
      },
      "key": "mume:13503248",
      "map_id": "13420",
      "mmapper_cell": [
        334,
        -155,
        0
      ],
      "name": "Before a Stone House"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T22:40:10.897Z"
  }
}
```

## What the picture shows

**View:** The camera is high, about 40 units up, tilted roughly 45° down, and looks almost due north (heading 4°). The viewed room is 13420, "Before a Stone House". The player's red figure stands near the centre of the frame, on open grass, with a cyan ring under it.

**What is drawn:**
- **Ground:** Olive-green grass with pale dirt paths crossing it. A brown, bare-earth band runs along the bottom (south) edge. A sandy, pale area fills the top-right (north-east).
- **Left (west), far:** A grey log cabin with a dark roof.
- **Top centre (north), far:** A thatched-roof hut with a wooden front, its door facing south toward the player.
- **Centre-left:** A north–south line of olive bushes, with a short vertical stack of dark grey stones near its top.
- **Centre-right:** A large rock and bush cluster, a rounded boulder, and a tall hedge of bushes running diagonally down the east side.
- **Near (south), bottom:** Several large grey boulders in a loose row along the south edge, one very large boulder at bottom-left.
- **Label:** "brush" sits at the right edge, over a bush. It is a client caption, not scenery.

**What looks wrong against the request:** The request asks for walls on both sides of a cave entrance. The picture shows no cave mouth, no cave, and no wall segments flanking an entrance. The only wall-like feature is the short stacked-stone column at centre-left, which is a single column, not a run of wall, and it is not clearly at an entrance. The bush line and boulder row are natural scenery, not built walls.

**Also seen:** A small dark grey block near the top-left-centre (around the hut's left) and a small dark stone at far left look like loose props, not walls.

**Likely target:** Room 13420, "Before a Stone House" (map id 13420). I am moderately sure it is the room the request concerns, since it is the viewed room. I am unsure which piece it means. The stacked-stone column is the closest candidate for a missing wall, but this is a guess; the cave entrance itself is not visible in this capture.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.793 (one owner per stretch; T4 "a hold names its taker"): the side is held by a miniature, house model, gem or instance icon that does not span it, and nothing closes the rest. Fix it there, not per room; close this map edit when that ticket's verification on this room passes. Filed 2026-12-02 from the root-cause folder (storage/rootcause-2026-12-02, the doors analyst's REQ list).

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.793 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Cause: 13420 north (the entrance) is drawn as the small knob rock and its whole side is held "knob" with no side pieces (baked data; 75 knob sides, all with none), so both flanks stand open. The hold is side_small.mouth_hold() returning None (read in code), in bake/side_pieces, which is House kit's: not edited. Fix: the knob holds only its own width and the rest of the line is coursed (FIX.793 T4). Not the same place as MAPEDIT.1325. No commit; branch claude/mapedit-1324-ad32f7 @ 240a21927b. View: cave-flanks:13420:side:north

## Status 2026-12-23

Looked into today; it waits on FIX.793, House kit: the knob beside a mouth.

## Independent review 2026-12-24 · b9a8766d3c · wave 2b reviewer (read-only agent, wrote none of the code)

- reviewer: wave 2b reviewer (read-only agent, wrote none of the code)
- model: Opus 5.6
- day: 2026-12-24
- sha: b9a8766d3c
- verdict: land
- check: test_side_small.py
- remaining: Its one finding, four doubled sides (106628 E, 111354 W, 115363 E, 14674 E), is met in fc4958d134, read by the lead; no other side changes against b9a8766d3c. Pictures after the bake.
- source: <storage>/mapedit-batch/1223/reports/review-wave2b.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

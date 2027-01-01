---
id: "MAPEDIT.1819"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0cdd081d56f00bb7092e51a4a27a12e3"
requested_at: "2026-12-30T21:50:06Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
landed: "a481c43ca9a8 2026-12-31"
landed_work: "e4ae573414b2"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes"]
review: {"reviewer": "a4eacf8ef167927ff", "model": "opus", "day": "2027-01-01", "sha": "7905a77fa829", "verdict": "land", "check": ["test_bridges_under.py"], "source": "<storage>/topics/town-reports-1231/REVIEW-landed.md", "landed": "a481c43ca9a8 2026-12-31", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# MAPEDIT.1819 — terrain under the bridge does not show water. General issue with the bridges, it feel like i have to

## Request and captured context

```json
{
  "context": {
    "current_room": "21959",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21959"
  },
  "created_at": "2026-12-30T21:50:06Z",
  "description": "terrain under the bridge does not show water. General issue with the bridges, it feel like i have to report every single one of the bridges which do not have an empty room below them. And even then half of them does not need it still",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 234370,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 356.2,
      "looking_down_degrees": 48.1,
      "position": [
        6386.37,
        40.45,
        1808.55
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "0cdd081d56f00bb7092e51a4a27a12e3",
  "rooms": [
    {
      "authored": {
        "centre": [
          425,
          -146
        ],
        "frame": "space:lorien",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          425,
          -146,
          0
        ]
      },
      "key": "mume:13599144",
      "map_id": "21959",
      "mmapper_cell": [
        425,
        -146,
        0
      ],
      "name": "Fountain Stream"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:50:12.510Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks almost due north (heading 356°) and tilts down about 48°, from high above and behind the player's room. The viewed room is Fountain Stream (map id 21959), which is also the current room. Its exits are north, south and west.

**2. What is drawn:**
- **North (far, top of frame):** a blue water area, a stream or pool, with grey-green banks and bushes. A dark grey block sits on the water near the centre-top.
- **Centre:** a pale stone bridge with railings runs across the frame, left to right (east-west). Under and south of its lower edge is flat grass, with a tan dirt strip, not water.
- **Centre-south:** a small brown figure (a creature or player) stands on open grass. A grey "NOT MAPPED" label floats above the bridge area.
- **Left (west):** a grey-brown building wall with windows, a round brown garden or fountain-like pattern on grass, and yellow autumn trees.
- **Right (east):** a stone wall, grey tree trunks, and a pale translucent disc floating near a tree.
- **Near (south, bottom):** grass and bushes. Yellow letters "A" and "S" float on the ground; "S" marks the south exit.

**3. What looks wrong:**
- The terrain directly beneath the bridge (the strip between the bridge and the grass to its south) shows grass and dirt, not water. This matches the request's complaint.
- Also seen: the "NOT MAPPED" label floats over the bridge area; the dark block floats on the water; the pale disc floats beside a tree; the "A" and "S" letters stand as exit markers on the ground.

**4. Likely target:** Fountain Stream (21959), the viewed room, most likely the bridge piece over the stream. Confidence is moderate: the room is clearly the viewed one, but I cannot confirm from the picture alone whether the bridge is this room's or a neighbour's.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Under the bridge at 21959 and 21966 the stream's water shows; every bridge whose words tell of water below has some.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1819.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-31

31 Dec: stream courses inside places and water under bridges are built on mapedit/streams-in-places-1230 and reviewed: fix first (seating of banks and walls, one water room below another, tests). Being mended; needs the bake. Review: storage/topics/lorien-1230/REVIEW-STREAMS.md.

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_bridges_under.py, test_frame_water_baked.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Picture of the baked world, 2026-12-31

21966 on 731735053e: water runs under the bridge. Right. The banks are MAPEDIT.1818. (storage/topics/town-reports-1231/pics-main/lorien-bridge.png)

## Independent review 2027-01-01 · 7905a77fa829 · a4eacf8ef167927ff

- reviewer: a4eacf8ef167927ff
- model: opus
- day: 2027-01-01
- sha: 7905a77fa829
- verdict: land
- check: test_bridges_under.py
- source: <storage>/topics/town-reports-1231/REVIEW-landed.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Retake 2027-01-01

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the bridge at 21959 and 21966 has its stream below it, but the words ask for every bridge and no picture shows another one
Missing view: rooms 2434, 3184, 7131, 21792 and 96230 (bridges whose words tell of water), each from the bank beside the deck at eye height, looking at the water under it; and rooms 21954 and 105228 (words without water), same view
Capture plan: 621923f8c277ed6164403cd3728b37432d642939796d29aef6301155dcb651f4

## Picture check 2027-01-01, main 7905a77fa8

Water under 2434, 3184, 21792, 96230 and 21959/21966; none wrongly under 21954 and 105228. One view still wanted: 7131 side-on from the bank.

## Picture check 2027-01-01, last view

7131 seen side-on from both banks: water runs under its bridge (storage/tmp/cave-door/7131/side90-eye, side270-eye). With the views above every bridge asked for has been seen; passes.

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.

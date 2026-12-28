---
id: "FIX.1969"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "geometry/presentation"
renamed_from: ["MAPEDIT.1554"]
owner: "unassigned"
request_id: "0b838dc2f0e835815c12b32848592e81"
requested_at: "2026-12-26T21:58:27Z"
verification: {"scenario": "A teleport with no room text is followed by a quiet look"}
topic_plan: "self"
fast_check: "teleport_look_smoke"
deep_check: "landing gate"
implementers: ["Get all, chest place, Halls of Mandos name", "f2703e80-d10d-4b01-b61e-cb81c4bd91d0", "local_loot", "loot and room data"]
landed: "4d0372c54d7f 2026-12-27"
review: {"reviewer": "indemma-reviewer (fresh subagent)", "model": "opus", "day": "2026-12-27", "sha": "632b390be843", "verdict": "land", "check": ["teleport_look_smoke"], "source": "review of the merge of main c7a5ea6b09, 12-27", "topic": {}, "recorded_by": "f2703e80-d10d-4b01-b61e-cb81c4bd91d0", "landed": "4d0372c54d7f 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1969 — At this point i was moved to hallf of mandos, but the room name did not arrive. this is a very speci

## Request and captured context

```json
{
  "context": {
    "current_room": "123249",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "123249"
  },
  "created_at": "2026-12-26T21:58:27Z",
  "description": "At this point i was moved to hallf of mandos, but the room name did not arrive. this is a very special case, but very confusing",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "adaf3ee1b647c15f65f8109a3b449754177b6bdd44544bdd6f98b87ed88033ee",
    "source": "map"
  },
  "picture": {
    "bytes": 112892,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1360.18,
        17.49,
        285.25
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "0b838dc2f0e835815c12b32848592e81",
  "rooms": [
    {
      "authored": {
        "centre": [
          111,
          -52
        ],
        "frame": "space:the-tower-hills",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-tower-hills",
        "position": [
          111,
          -52,
          0
        ]
      },
      "key": "mume:11104673",
      "map_id": "123249",
      "mmapper_cell": [
        111,
        -52,
        0
      ],
      "name": "Tower Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-26T21:58:33.978Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 0) from above, tilted about 46 degrees down, with a 40-degree field of view. The player stands on a dirt path near the centre-bottom of the view. The viewed and current room is Tower Hills (map id 123249), not Halls of Mandos.

**2. What is drawn:**
- **Ground:** a wide brown dirt path running up the middle, with darker patches at the edges.
- **Boulders:** large pinkish-grey rocks line both sides of the path, left and right, and extend toward the top of the view. Two smaller dark rocks sit right of centre, near the player.
- **Foliage:** dark green trees and bushes fill the top corners and the upper edges.
- **Player:** a small figure in the centre with a cyan ring marker at its feet.
- **Labels:** a top-left panel reads "Tower Hills", "#123249", "Exits: north, south", and "Drawn: tower entrance south".
- **Minimap:** a tan path with a white marker at its end, top right.
- **Chat log:** the scrollback shows the "dark sky" vision and "You gasp and find yourself in the Halls of Mandos", then a Welcome to MUME hint.

**3. What looks wrong against the request:**
- The request says the player was moved to Halls of Mandos but no room name arrived. The 3D view and info panel still show Tower Hills, so the room name was never shown for the Halls of Mandos arrival. The picture appears to be captured before or without that move.
- No Halls of Mandos room is in the captured context, so nothing on the map corresponds to the arrival.
- Also seen: the info panel's "Drawn: tower entrance south" is a label, not a visible room in the picture.

**4. Likely target:** The request most likely points at the missing room-name update on the move into Halls of Mandos, which is not captured here. The captured Tower Hills room (123249) is only the room the player left, so it is the closest piece but not the cause. Confidence in this reading is moderate; I can't see the arrival state in the picture itself.

_Read at intake on 2026-12-26 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- A move MUME reports with no room text (a teleport) is followed by one quiet `look`, so the room's name arrives without the player typing anything.
- A walked move and a move followed by its room text send nothing.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1554.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-27 · 4997c0b4e4d4 · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 4997c0b4e4d4
- verdict: land
- check: teleport_look_smoke
- source: subagent adb9582ba45e81021 final report, 2026-12-27
- recorded_by: f2703e80-d10d-4b01-b61e-cb81c4bd91d0

## Independent review 2026-12-27 · 4d0372c54d7f · indemma-reviewer subagent

- reviewer: indemma-reviewer subagent
- model: claude-opus-5-6
- day: 2026-12-27
- sha: 4d0372c54d7f
- verdict: land
- check: teleport_look_smoke
- source: subagent adb9582ba45e81021 report at this SHA, 2026-12-27
- recorded_by: f2703e80-d10d-4b01-b61e-cb81c4bd91d0

## Independent review 2026-12-27 · 632b390be843 · indemma-reviewer (fresh subagent)

- reviewer: indemma-reviewer (fresh subagent)
- model: opus
- day: 2026-12-27
- sha: 632b390be843
- verdict: land
- check: teleport_look_smoke
- source: review of the merge of main c7a5ea6b09, 12-27
- recorded_by: f2703e80-d10d-4b01-b61e-cb81c4bd91d0

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

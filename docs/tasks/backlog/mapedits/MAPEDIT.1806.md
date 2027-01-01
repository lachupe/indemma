---
id: "MAPEDIT.1806"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "55e834f70668ac44b80c0181962072ad"
requested_at: "2026-12-30T02:22:50Z"
reporter: "86c4c606"
verification: {"visual": "A picture shows it as the acceptance says"}
topic_plan: "self"
fast_check: "quick_strip_smoke or room_card_smoke"
deep_check: "landing gate"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and small map fixes", "mume-7c"]
landed: "6431d0538d21 2026-12-31"
review: {"reviewer": "fresh indemma-reviewer a41081914c9fd7c5b", "model": "opus", "day": "2026-12-30", "sha": "c9f425faf5a3", "verdict": "land", "check": ["quick_strip_smoke"], "source": "storage/topics/mapfix-1230/review-1806-1807.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "6431d0538d21 2026-12-31"}
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# MAPEDIT.1806 — would be nice quick action here to pour water into water container

## Request and captured context

```json
{
  "context": {
    "current_room": "117078",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117078"
  },
  "created_at": "2026-12-30T02:22:50Z",
  "description": "would be nice quick action here to pour water into water container",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 174912,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3488,
        23.05,
        1219.76
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "55e834f70668ac44b80c0181962072ad",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -110
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          244,
          -110,
          0.434782594442368
        ]
      },
      "key": "mume:15496063",
      "map_id": "117078",
      "mmapper_cell": [
        244,
        -110,
        0
      ],
      "name": "Sign of the Prancing Pony Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T02:22:58.793Z"
  }
}
```

## What the picture shows

**View:** The camera stands inside the room, high and looking north (heading 0), tilted down about 46°. The player is in the Sign of the Prancing Pony Inn (map id 117078), the current and viewed room. The player figure stands near the centre-bottom of the view.

**What is drawn:**
- **Ground:** grey-blue cobblestones fill the floor. A dark, smoky shadow patch lies across the centre-middle of the floor.
- **Fountain:** a large round grey-stone basin with blue water, lower right of the view. It sits south-east of the player, nearer the camera. A label at the top left reads "large fountain made from grey stone, pours water from its centre".
- **Far (north) wall:** dark timber-framed wall with a lit window (orange glow) in the upper centre, green shutters on either side, and a lighter stone stair or doorway in the centre.
- **Left and right walls:** an orange light patch on the left wall, and a hanging sign or banner on the right wall.
- **Ceiling:** open timber trusses and beams across the top.
- **Props:** a dark upright post or block lower centre-left.
- **Figure:** the player stands with a cyan target ring at its feet.

**What looks wrong against the request:** Nothing in the room geometry is broken. The request is for a quick action (a macro or button) to pour water into a water container, not a map change. The "bug report" box at centre-screen shows the request text being typed, cut off at the start, so the wording is not reliable from the picture alone.

**Also seen:** the chat log shows "You drink the water" and a clear liquid, so the player has drunk from this fountain recently.

**Likely target:** room 117078, Sign of the Prancing Pony Inn, specifically its large fountain. Confidence is high that this is the room and feature meant, but the request is about a command, so the map itself needs no change.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In a room with a water source (a fixture whose kind can fill), a quick action offers to fill a water container the character is known to carry; a click sends the same command the thing card's Fill sends.
- Nothing is offered without a water source, without a known drink container, or when the container is known to be full; the client sends no command of its own to find out.
- The offer names the container and leaves when it no longer applies.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1806.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · c9f425faf5a3 · fresh indemma-reviewer a41081914c9fd7c5b

- reviewer: fresh indemma-reviewer a41081914c9fd7c5b
- model: opus
- day: 2026-12-30
- sha: c9f425faf5a3
- verdict: land
- check: quick_strip_smoke
- source: storage/topics/mapfix-1230/review-1806-1807.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.

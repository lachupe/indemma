---
id: "MAPEDIT.1773"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b3ca7d9c7cf7f85a971c54ffa5ab19b9"
requested_at: "2026-12-29T19:59:49Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Open the inn window, press Quit now, cancel"}
topic_plan: "self"
fast_check: "log_off_smoke"
deep_check: "log_off_smoke"
landed: "97fb9a4909b5 2026-12-30"
landed_work: "81492117f3b2"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["log_off_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "97fb9a4909b5 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
stage: "shots"
stage_note: "Missing to close: the picture check (the request stores a camera)"
---

# MAPEDIT.1773 — The inn dialog is missing the QUIT NOW option

## Request and captured context

```json
{
  "context": {
    "current_room": "117079",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117079"
  },
  "created_at": "2026-12-29T19:59:49Z",
  "description": "The inn dialog is missing the QUIT NOW option",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 106400,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3488,
        17.83,
        1195.41
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "b3ca7d9c7cf7f85a971c54ffa5ab19b9",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -109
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
          -109,
          0.5
        ]
      },
      "key": "mume:11103264",
      "map_id": "117079",
      "mmapper_cell": [
        244,
        -109,
        0
      ],
      "name": "Prancing Pony Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T19:59:56.160Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands inside the room, looking north (heading 0) and tilted about 46° down, with a 40° field of view. It is roughly head-height above the floor and behind the player. The player is Idwar, standing near the centre of the view. The captured room is 117079, Prancing Pony Inn, which the player is in.

**2. What is drawn:**
- **Ground:** a wide plank floor in warm brown wood, lit amber.
- **Walls:** timber-framed, with dark beams and pale plaster panels. They run along the left and right edges and across the far (north) side.
- **Ceiling:** dark wooden beams cross the top of the view.
- **Props:** a dark wooden bench or table on the left, mid-distance. Another dark bench or chair sits on the right, nearer the camera. A wall-mounted lantern or candle is on the right wall.
- **Figure:** Idwar, in a dark cloak, at centre, with a cyan selection ring at his feet.
- **Labels/UI:** the room name "Prancing Pony Inn" and exits "north, south, west" at top left. A minimap top right shows nearby rooms, including Lodging Foyer, Lounge, Guard Tower and a Weapon Shop. A bug-report box at the bottom holds the text "The inn dialog is missing the QUIT NOW option".
- **Dialog:** an "Inn" window centred on screen. It says "Offer asks the innkeeper what a day's rent costs." Its buttons are **Retire**, **Rent and log off** and **Offer**.

**3. What looks wrong against the request:**
- The Inn dialog has no **QUIT NOW** button. The three buttons are Retire, Rent and log off, and Offer. The request asks for QUIT NOW to be added. The picture does not say where it should go.
- Also seen: the chat log and the bug-report entry overlap the lower-left of the view. Nothing in the 3D room looks broken, with no gaps, floating or sunken pieces visible.

**4. Likely target:** The dialog is the inn dialog for room 117079 (Prancing Pony Inn). I am fairly sure of this, since the dialog is open in this room and the request names it. Whether the button set comes from the room's overlay file (data/world_overlay.json) is a guess I cannot confirm from the picture.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The innkeeper's window has Quit now, with the log-off window's two confirmations; nothing is sent before the second.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1773.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · 81492117f3b2 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 81492117f3b2
- verdict: land
- check: log_off_smoke
- remaining: none
- source: storage/tmp/hardening/review-evening.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: log_off_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

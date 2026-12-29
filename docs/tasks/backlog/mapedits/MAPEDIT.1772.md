---
id: "MAPEDIT.1772"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2f7d6a15d1aeb1f540e72b3295e3a59d"
requested_at: "2026-12-29T19:57:12Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
track: "Hardening"
user_word: {"quote": "Close all this tickets", "day": "2026-12-29", "source": "Hardening session, answering the list of six", "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-29"
---

# MAPEDIT.1772 — why is the color of tell to me different and has a background?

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
  "created_at": "2026-12-29T19:57:12Z",
  "description": "why is the color of tell to me different and has a background?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 102246,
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
  "request_id": "2f7d6a15d1aeb1f540e72b3295e3a59d",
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
    "received_at": "2026-12-29T19:57:24.644Z"
  }
}
```

## What the picture shows

**View:** The camera stands inside the Prancing Pony Inn (map id 117079), facing north (heading 0), tilted about 46° down, at height 17.83. The player Idwar stands near the centre of the view.

**What is drawn:**
- **Ground:** a warm brown plank floor covering most of the view.
- **Walls:** half-timbered walls with pale grey-blue plaster panels on the left and right. Dark beams run across the top, and a darker opening or passage is visible at the far (north) wall.
- **Props:** a dark wooden bench on the left-middle floor, a bench or chair at the right-middle by the wall, and another dark bench at lower right.
- **Figures:** Idwar, in a dark cloak, with a teal ring marker under the feet.
- **Overlay:** a minimap at top right shows Prancing Pony, Lodging Foyer, Lounge, Guard Tower, Weapon Shop and Metalwork. A "bug report" text box is open at bottom centre.

**What looks wrong against the request:** The request is about chat text, not the map. In the chat log at bottom left, the line "Destin tells you 'aha nods, no problemmo...'" is drawn in pale green-yellow with a dark grey-green background box. Other incoming lines, such as "Destin says..." and "Destin utters...", are cyan or white with no box. The "You tell Destin..." line is green and has no box. The reported difference is most likely the tell-to-me line having its own highlight colour and background. The map itself shows nothing that matches the request.

**Also seen:** The bug report box covers part of the screen and contains the typed text "...olor of tell to me different and has a background?". The map has no visible gaps or broken pieces.

**Which pieces the request points at:** Probably no room or map piece. The most likely target is the chat-log styling for incoming tells, on the Prancing Pony Inn view (117079). Confidence is moderate for the chat line and low for any map link.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1772.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Cause: a highlight rule '* tells you *' (green, bold, pulse) in the player's core.txt, most likely from the old starter highlights; new installs do not have it. Nothing changed. Asked the user whether to switch it off for everyone who still has the old default (recommended yes).

## Note 2026-12-29

Closed on the user's word, 2026-12-29, nothing changed. The rule '* tells you *' (green bold pulse) came from the old starter highlights by the code's evidence; this PC's core.txt and idwar.txt do not hold it, so it is on the machine the user played on. #unmark removes it.

## Closed by the user, 2026-12-29

> Close all this tickets

Source: Hardening session, answering the list of six. Recorded by 46f91bd7-5e26-53a3-a65b-c0a9a926bf40.

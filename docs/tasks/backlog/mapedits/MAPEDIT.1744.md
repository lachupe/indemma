---
id: "MAPEDIT.1744"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"
request_id: "f9b5cc27af65d52c7be4439c985e0223"
requested_at: "2026-12-29T01:17:50Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "In the game menu World stands above Exit Indemma."}
topic_plan: "self"
fast_check: "offline_world_smoke"
deep_check: "none"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "e454077efda9", "verdict": "land", "check": ["offline_world_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-who.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "ui-session"]
stage: "handed-over"
branch: "integration/bake-1229-1300@e454077efda9b1aa70a9edd9fc8f02d3b21ef9db"
worktree: "mume3d-hs-map"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "machine": "archalpha", "worktree": "mume3d-hs-map", "branch": "integration/bake-1229-1300@e454077efda9b1aa70a9edd9fc8f02d3b21ef9db", "started": "2026-12-29T18:23:14Z"}
---

# MAPEDIT.1744 — in main menu, move worlf higher, above exit

## Request and captured context

```json
{
  "context": {
    "current_room": "3764",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3764"
  },
  "created_at": "2026-12-29T01:17:50Z",
  "description": "in main menu, move worlf higher, above exit",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 155424,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.4,
      "looking_down_degrees": 33.8,
      "position": [
        3244.67,
        34.26,
        -413.88
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f9b5cc27af65d52c7be4439c985e0223",
  "rooms": [
    {
      "authored": {
        "centre": [
          229,
          -6
        ],
        "frame": "space:minas-brethil",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:minas-brethil",
        "position": [
          229,
          -6,
          0
        ]
      },
      "key": "mume:184276",
      "map_id": "3764",
      "mmapper_cell": [
        229,
        -6,
        0
      ],
      "name": "Inside the Gates"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T10:26:09.438Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0.4°) from above and behind, tilted about 34° down with a 40° field of view. The viewed room is 3764, "Inside the Gates", which the context and the on-screen description both name. The player is probably in this room, but the picture does not confirm it.

**What is drawn:**
- **Ground:** Cobblestones fill the central courtyard, with a grey-brown tone. Dirt-coloured open ground surrounds the walls to the left and far back.
- **Walls:** Pale stone walls border the courtyard. A tall stone block with a wooden door stands on the left (west side of the room). A taller stone building with a gate-like opening sits at the far end (north). A wide stone block runs along the right (east).
- **Roofs:** Flat grey-brown roofs cover the buildings on both sides.
- **Props:** A dark, mossy boulder sits near the left wall. A grey, semi-transparent slab lies along the lower left.
- **Figure:** A small humanoid figure stands on the cobbles near the centre of the view. A cyan ring is drawn under it, marking it as selected.
- **Arrow:** A small upward arrow floats at ground height just left of centre, beside the mossy boulder and near the west wall.

**What looks wrong against the request:**
- The request asks to move "worlf" higher, above the exit. The figure stands at ground level on the cobbles, not raised above anything.
- The small arrow near the west wall appears to mark an exit, but it sits at ground level. The request's "above exit" would put the figure above that arrow's position, which is unclear from the picture.
- The request says "in main menu," but the screen shows an open bug-report text box over the game view, not a main menu.

**Also seen:** The grey semi-transparent slab at lower left looks like a stray or unfinished piece. The room description lists a south exit as a closed door, but no south door is clearly visible.

**Likely target:** Room 3764 "Inside the Gates" (map id 3764). I am fairly confident about the room, since it is the only captured room and the stone courtyard matches its description. I am less sure about which piece "worlf" refers to: the centre figure is my best guess, and the floating arrow is a guess for the exit.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In the game menu World stands above Exit Indemma.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1744.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

Already answered by ed2af0edc3, in integration/bake-1229-1300; `offline_world_smoke`.

## Independent review 2026-12-29 · e454077efda9 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: e454077efda9
- verdict: land
- check: offline_world_smoke
- remaining: none
- source: storage/tmp/hardening/review-who.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

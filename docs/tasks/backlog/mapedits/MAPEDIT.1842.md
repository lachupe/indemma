---
id: "MAPEDIT.1842"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c1644a27ccf6a22aaace363838a55249"
requested_at: "2026-12-31T15:34:42Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
review: {"reviewer": "floors reviewer (fresh)", "model": "opus", "day": "2026-12-31", "sha": "875a7cf1d057", "verdict": "land", "check": ["test_fornost_hand_turns.py"], "remaining": "picture of the passage, not a real opening: ticket stays open; view 17857", "source": "<storage>/topics/town-reports-1231/REVIEW-floors.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
user_word: {"quote": "Screenshots look great. Close the tickets", "day": "2027-01-02", "source": "the user in the map edit session", "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
closed: "2027-01-02"
---

# MAPEDIT.1842 — the gate gott be better and could be even real, showin the room below (a bit)

## Request and captured context

```json
{
  "context": {
    "current_room": "17857",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17857"
  },
  "created_at": "2026-12-31T15:34:42Z",
  "description": "the gate gott be better and could be even real, showin the room below (a bit)",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 115418,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 267.4,
      "looking_down_degrees": 33.6,
      "position": [
        3059,
        6.15,
        -352
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "c1644a27ccf6a22aaace363838a55249",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -13
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          217,
          -13,
          1
        ]
      },
      "key": "mume:4294321",
      "map_id": "17857",
      "mmapper_cell": [
        219,
        -15,
        0
      ],
      "name": "Above the Gate of Fornost"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-31T15:34:48.417Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands inside room 17857 (Above the Gate of Fornost) at height about 6 units and looks west (heading 267°), tilted about 34° down. The viewed room is 17857, which is also the current room.

**2. What is drawn:**
- **Ground:** Pale tan wooden planks cover the whole floor, with a slightly warm, lit look.
- **Far wall (west, ahead):** Beige stone blocks fill the top of the view. I see no door or opening in this wall in the picture, though the room lists a west door.
- **Right side:** A dark timber frame or post with a horizontal beam stands near the right edge, with a dark box-like prop or barrel beside it at upper right.
- **Centre:** A flat rug sits on the planks, with a dark brown lattice or frame pattern on tan. The tooltip reads "Rug". It looks like a thin tile lying on the floor.
- **Floor edges:** No stairs, hole, or opening down is visible.
- **Overlay:** A minimap at top right shows the Fornost area with the current room marked. A bug-report box at lower centre holds the player's text. Chat shows offline messages.

**3. What looks wrong against the request:**
- The request asks for a better gate and to show "the room below (a bit)". No gate is visible, and no room below is shown. The room lists only east and west exits, with no down exit, so the "room below" has no captured counterpart.
- The rug, a floor prop, is the only object drawn in the centre. It is not a gate.
- Also seen: the west door named in the exits is not visible in the far wall. The timber frame at right looks like a floating or overlapping prop, but this is a guess.

**4. Likely pieces:** Room 17857 (Above the Gate of Fornost, map id 17857) is the subject, with high confidence. The request most likely concerns the west wall and its door, or the missing gate and downward view. I am unsure which of these the player means. No other room or id appears in the context.

_Read at intake on 2026-12-31 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1842.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 875a7cf1d057 · floors reviewer (fresh)

- reviewer: floors reviewer (fresh)
- model: opus
- day: 2026-12-31
- sha: 875a7cf1d057
- verdict: land
- check: test_fornost_hand_turns.py
- remaining: picture of the passage, not a real opening: ticket stays open; view 17857
- source: <storage>/topics/town-reports-1231/REVIEW-floors.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Closed by the user, 2027-01-02

> Screenshots look great. Close the tickets

Source: the user in the map edit session. Recorded by 2e348d3e-1bd7-53f9-a43e-a98404ee970d.

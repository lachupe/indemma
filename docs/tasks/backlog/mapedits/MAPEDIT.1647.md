---
id: "MAPEDIT.1647"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b00df5ac08151e33d5fea3815f6e236c"
requested_at: "2026-12-29T15:27:10Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The character sheet shows which of the seven ages you are in and how far into it"}
topic_plan: "self"
fast_check: "character_sheet_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "7c0f0db485fd 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["character_sheet_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-1647.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "7c0f0db485fd 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1647 — age may get an uplift, take help files, race and show which AGE the char is in and how far in it. In

## Request and captured context

```json
{
  "context": {
    "current_room": "18053",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "18053"
  },
  "created_at": "2026-12-29T15:27:10Z",
  "description": "age may get an uplift, take help files, race and show which AGE the char is in and how far in it. In some graphical way, i guess but small",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 161748,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        -445,
        26.25,
        1256.81
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "b00df5ac08151e33d5fea3815f6e236c",
  "rooms": [
    {
      "authored": {
        "centre": [
          -2,
          -112
        ],
        "frame": "space:halls-of-awaiting",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:halls-of-awaiting",
        "position": [
          -2,
          -112,
          0
        ]
      },
      "key": "mume:2178027",
      "map_id": "18053",
      "mmapper_cell": [
        -2,
        -112,
        0
      ],
      "name": "Halls of Awaiting"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:27:17.333Z"
  }
}
```

## What the picture shows

**1. View:** The camera uses heading 0 (north is up on the map), looks down about 46 degrees, and stands at height 26.25. The viewed and current room is Halls of Awaiting (map id 18053). The screenshot is a 2D client window, not a close-up of the map. A large Character panel covers most of the 3D view, and the game text log and prompt sit on the left.

**2. What is drawn:**
- **Left (west), near the top-left:** a grey stone wall with brickwork, and a tan, slanted, rounded shape against it that could be a wall or stair edge (guess).
- **Centre-left, middle band:** a lighter tan surface running diagonally, likely a path or stone floor (guess).
- **Lower left:** a dark, dimly lit ground area with a few darker stones.
- **Right edge:** a dark cobbled or stone ground with a faint orange ring near the bottom centre, around the middle of the screen.
- **Overlay:** the Character window (Agronom, Level 29 Warrior, Man (Dúnadan), Renown, stats, vitals, carried weight). A "bug report" box at the bottom reads "far in it. In some graphical way, i guess but small".
- **Room text (left):** "Halls of Awaiting #18053", the room description, "Exits: north, east, south, west", and a mailbox.

**3. What looks wrong against the request:**
- The request asks to show which AGE the character is in and how far in it. Nothing on screen shows an age name, age progress, or an age indicator. The Character panel shows race, level, experience and travel points, but no age.
- The request asks for help files and race display. "Man (Dúnadan)" is shown in the Character panel, but no help file is visible.
- The bug report text is cut off mid-sentence, so the full request is only partly visible.

Also seen: the Character panel hides most of the 3D view, so the room's walls and floor cannot be judged. The stone and tan shapes on the left look unclear and possibly overlapping.

**4. Likely target:** The request most likely points at the viewed room, Halls of Awaiting (map id 18053), as the place where the age indicator should appear. Confidence is moderate. The picture does not show the age feature itself, so the request must be worked from the text.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The character sheet shows which of the seven ages you are in and how far into it.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1647.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`character_sheet_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: character_sheet_smoke
- remaining: none
- source: storage/tmp/hardening/review-1647.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

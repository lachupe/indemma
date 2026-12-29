---
id: "MAPEDIT.1645"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f6edaf2d7b49caf0b8d9fbb4aeffc1a7"
requested_at: "2026-12-29T14:52:18Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "News and sign readings no longer fill the Log once their window shows them"}
topic_plan: "self"
fast_check: "wave4_dialogs_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "ab13a19bfb52 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["wave4_dialogs_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "ab13a19bfb52 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1645 — news reading results show up in the log

## Request and captured context

```json
{
  "context": {
    "current_room": "117091",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117091"
  },
  "created_at": "2026-12-29T14:52:18Z",
  "description": "news reading results show up in the log",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 181836,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 48.1,
      "position": [
        3444,
        35.04,
        1245.35
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f6edaf2d7b49caf0b8d9fbb4aeffc1a7",
  "rooms": [
    {
      "authored": {
        "centre": [
          241.25,
          -111
        ],
        "frame": "space:bree",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          241,
          -111,
          0.347826093435287
        ]
      },
      "key": "mume:6790524",
      "map_id": "117091",
      "mmapper_cell": [
        241,
        -111,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T14:52:29.196Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks straight north (heading 0, north up) from above, tilted about 48° down, with a 40° field of view. It is high, around y=35, over the viewed room, Old East Road (map id 117091). The player's character stands in the street near the lower centre of the view.

**2. What is drawn:**
- **Ground:** grey-blue cobblestone road running north-south through the centre. Green grass lies beyond a dark wall to the east (right of view).
- **Walls:** A tall dark stone or fence wall runs along the right (east) side of the road. Half-timbered buildings with dark beams and orange-lit windows fill the left (west) side and the upper background (north).
- **Props and figures:** A small figure stands near the bottom centre. A dark figure and a lamp are farther north. An orange ring marks a spot on the ground to the right of the character.
- **Labels:** A minimap at top right shows "Lodging Foyer", "The Prancing Pony Lounge" and "Brightwater Bakery" with a white position dot.
- **Overlay:** A "bug report:" input box sits over the lower centre with the text "news reading results show up in the log". The transcript log lower left shows recent system messages, including mapedit request lines, and a "Return to live" button.

**3. What looks wrong against the request:** The request describes a client bug, not a map change. Nothing in the 3D street contradicts it. The relevant part is the transcript log: the last visible lines are mapedit and recent-change messages, and no news reading results appear there. Also seen: nothing in the room geometry looks broken, floating or missing.

**4. Pieces the request points at:** The request most likely concerns the client's transcript log and news reading output, not a specific room. The viewed room is Old East Road, map id 117091 (key mume:6790524). This is confident for the view, but the link to the map is weak; the screenshot is mainly a bug report about the log. A worker should not change map geometry for this request.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- News and sign readings no longer fill the Log once their window shows them.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1645.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`wave4_dialogs_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: wave4_dialogs_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: wave4_dialogs_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

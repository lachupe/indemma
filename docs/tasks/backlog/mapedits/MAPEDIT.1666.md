---
id: "MAPEDIT.1666"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"
request_id: "46662f0139ef319ac5eb2f02b329f121"
requested_at: "2026-12-28T17:20:10Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The lower right windows show only the open group's tabs."}
topic_plan: "self"
fast_check: "info_window_smoke"
deep_check: "none"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "e454077efda9", "verdict": "land", "check": ["info_window_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-who.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "ui-session"]
stage: "handed-over"
branch: "integration/bake-1229-1300@e454077efda9b1aa70a9edd9fc8f02d3b21ef9db"
worktree: "mume3d-hs-map"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "machine": "archalpha", "worktree": "mume3d-hs-map", "branch": "integration/bake-1229-1300@e454077efda9b1aa70a9edd9fc8f02d3b21ef9db", "started": "2026-12-29T18:23:03Z"}
---

# MAPEDIT.1666 — we should split this windows into groups already now.

## Request and captured context

```json
{
  "context": {
    "current_room": "69",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "69"
  },
  "created_at": "2026-12-28T17:20:10Z",
  "description": "we should split this windows into groups already now.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 136544,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 306.6,
      "looking_down_degrees": 8.7,
      "position": [
        29,
        -8.06,
        24
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "46662f0139ef319ac5eb2f02b329f121",
  "rooms": [
    {
      "authored": {
        "centre": [
          28,
          -36.5
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          2
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          28,
          -37,
          -2
        ]
      },
      "key": "mume:5880434",
      "map_id": "69",
      "mmapper_cell": [
        25,
        -36,
        0
      ],
      "name": "Kizdin Crafts"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T17:20:16.688Z"
  }
}
```

## What the picture shows

**1. View:** The camera sits south-east of the viewed room and looks north-west (heading about 307°, a little over 90° from north, so mostly toward the west wall of the room). It looks slightly downward (about 9°) at eye level. The viewed room is Kizdin Crafts (map id 69), the current room, with exits west and down. The text on screen matches it: a majestic entranceway to a cavern to the west, with a corridor sloping up.

**2. What is drawn:**
- **Ground:** Dark grey-brown stone flagstones fill the lower right and centre. A bright tan step or ledge runs along the lower right edge.
- **Walls:** Large tan sandstone blocks with grooved joints fill the centre and right. A tall vertical pillar or doorframe stands at the right-centre.
- **Openings:** A dark stone arch on the left, with a black void above it, is the passage west. A small down-arrow marker sits on the floor near the lower right, standing for the down exit.
- **Props:** Small orange-diamond ornaments sit along the top of the wall. A dark, wet-looking edge runs along the lower left.
- **Overlay:** The Field Intel panel is open over the lower centre, with a bug-report box containing the request text. A minimap sits at top right.

**3. What looks wrong against the request:** The request ("we should split this windows into groups already now") is a UI remark, not a map change. It concerns the Field Intel panel, where the tab buttons (Who, Where, Whois, Quests, Achievements; Track, Locate, Scout, Custom) sit in two rows in one window. Nothing in the 3D room needs changing for it.
- Also seen: the bug-report text is cut off at the start ("ould split…"), and the down-arrow marker sits on the floor rather than at a visible stair.

**4. Likely target:** The Field Intel window, not a room. Confidence is low that the request is for the mapper at all. Kizdin Crafts (id 69) is the only captured room, and it is only the viewed room, not a clear target.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The lower right windows show only the open group's tabs.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1666.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

Already answered by 0f83eeb3aa, in integration/bake-1229-1300; `info_window_smoke`.

## Independent review 2026-12-29 · e454077efda9 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: e454077efda9
- verdict: land
- check: info_window_smoke
- remaining: none
- source: storage/tmp/hardening/review-who.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

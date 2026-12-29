---
id: "MAPEDIT.1752"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2a1c9cd5b0f0b14854b7032d6b739685"
requested_at: "2026-12-29T15:57:22Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "News and sign readings no longer fill the Log once their window shows them"}
topic_plan: "self"
fast_check: "thing_card_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "0535687e93ca 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["thing_card_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "0535687e93ca 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1752 — oh boy, can we hide this sign post reading result somehow?? But not line by line?

## Request and captured context

```json
{
  "context": {
    "current_room": "1855",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1855"
  },
  "created_at": "2026-12-29T15:57:22Z",
  "description": "oh boy, can we hide this sign post reading result somehow?? But not line by line?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 77902,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1395,
        31.16,
        900.1
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "2a1c9cd5b0f0b14854b7032d6b739685",
  "rooms": [
    {
      "authored": {
        "centre": [
          113,
          -90
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          113,
          -90,
          2.02955174446106
        ]
      },
      "key": "mume:16717883",
      "map_id": "1855",
      "mmapper_cell": [
        113,
        -90,
        0
      ],
      "name": "Greenholm Junction"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T15:57:28.863Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0), tilted about 46° downward, at height y≈31 and roughly over the middle of the viewed room, Greenholm Junction (map id 1855). The player's character stands in the lower centre of the view, on the same room, so the camera is above and behind it.

**What is drawn:**
- **Ground:** dark, almost black road surface spanning the lower and middle part of the view, with a faint lighter band running left to right across the centre. The scene is at night.
- **Signpost:** a wooden post with crossed arms, right of centre and slightly above the player. An orange selection arc lies on the ground around its base.
- **Player figure:** centre-bottom, with a teal ring beneath it.
- **Walls and terrain:** a large dark rock or cliff mass fills the upper half and upper right, with pale, jagged stone faces.
- **Floating panel:** a tooltip box to the right of the signpost, titled "Signpost", reads "An old signpost stands next to a junction in the road." with "Examine" and "Read" buttons.
- **Screen overlays (not 3D):** a text-based map on the left, a room header and description top-left, a minimap top-right, and a bug-report input at bottom centre.

**What looks wrong against the request:**
- The request asks to hide the signpost's reading result without showing it line by line. The floating "Signpost" tooltip box beside the post is the closest thing to a reading output in the 3D view. It should be hidden or not shown on read. The request does not say what it should become, so the exact replacement is unclear.
- No reading text is visibly drawn line by line in the 3D scene itself.

**Also seen:**
- The orange arc on the ground and the teal ring under the player are selection/target markers.
- The left-side ASCII map overlaps the scene edge.
- The bug-report text box is partly covering the bottom of the view.

**Likely target:** Greenholm Junction (map id 1855). Confidence is high, since it is the viewed and current room and the signpost is in its description. The tooltip panel near the signpost is the likely piece the request points at (moderate confidence). I could not identify a separate room or other piece.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- News and sign readings no longer fill the Log once their window shows them.
- With several signs in a room, a sign's words now stay on the sign whose card is open.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1752.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`thing_card_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: thing_card_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: thing_card_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

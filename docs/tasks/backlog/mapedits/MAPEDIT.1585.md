---
id: "MAPEDIT.1585"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Bugfixing"
request_id: "9e067617116d30cf683e9b06dd224ae4"
requested_at: "2026-12-28T17:06:47Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "the user's view, before and after, shows the acceptance"}
topic_plan: "self"
fast_check: "map-edit checks"
deep_check: "landing gate and pictures"
stage: "in-progress"
branch: "mapedit/1583-pond-hall-1228"
worktree: "mume3d-bf-1583"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1583", "branch": "mapedit/1583-pond-hall-1228", "started": "2026-12-28T18:18:59Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "38e6029b305b", "verdict": "hold", "check": ["test_gate_of_its_wall.py"], "source": "storage/topics/bugfixing-1224b/review-independent-141.md", "holders": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# MAPEDIT.1585 — The archway is not dwarven and does not fit the doorway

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
  "created_at": "2026-12-28T17:06:47Z",
  "description": "The archway is not dwarven and does not fit the doorway",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 119562,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 264,
      "looking_down_degrees": -12,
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
  "request_id": "9e067617116d30cf683e9b06dd224ae4",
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
    "received_at": "2026-12-28T17:07:04.012Z"
  }
}
```

## What the picture shows

Kizdin Crafts (69). At the west doorway a plain round arch and projecting keystone leave black triangular corners under a rectangular lintel. Use the dwarven lining and fill both gaps. Check the opening from both sides.

_Read at intake on 2026-12-28 from the player's picture of the view (Codex); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The west doorway of 69 has an angular dwarven surround that fills the cut, without black corners, from 69 and from 68.
- Other dwarven doorways with the same round arch are counted; a fault of the rule is cured in the rule.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1585.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Blue Mountains assessment

The west opening joins 69 to 68. Fit the angular dwarven surround to the cut and close the corner gaps. Recheck from both sides after FIX.2197, the black geometry over the adjoining halls.

## Decisions and evidence

28 Dec, agreed with the Blue Mountains session (board e03fa375419b): gate-wide on the fitted dwarven side, 69 west included; the clear opening is kept; natural/natural and look-only faces keep the rock arch; Moria is excluded (by their message, on the user's word).

## Independent review 2026-12-29 · 38e6029b305b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 38e6029b305b
- verdict: hold
- check: test_gate_of_its_wall.py
- source: storage/topics/bugfixing-1224b/review-independent-141.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

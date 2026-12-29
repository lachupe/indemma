---
id: "MAPEDIT.1584"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3d28aaec9006b690bbf64160539c085a"
requested_at: "2026-12-28T17:02:44Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "the user's view, before and after, shows the acceptance"}
topic_plan: "self"
fast_check: "map-edit checks"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "db18f0915337 2026-12-29"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "ce7601a6321a", "verdict": "land", "check": ["test_rejected_drying_rail.py"], "source": "storage/topics/bugfixing-1224b/review-independent-143.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "db18f0915337 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1584 — this model has to go

## Request and captured context

```json
{
  "context": {
    "current_room": "76",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "76"
  },
  "created_at": "2026-12-28T17:02:44Z",
  "description": "this model has to go",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 128556,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 169.1,
      "looking_down_degrees": -1.6,
      "position": [
        50.5,
        1.14,
        144
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "3d28aaec9006b690bbf64160539c085a",
  "rooms": [
    {
      "authored": {
        "centre": [
          29.25,
          -44
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          29,
          -44,
          0
        ]
      },
      "key": "mume:15777097",
      "map_id": "76",
      "mmapper_cell": [
        28,
        -44,
        0
      ],
      "name": "Felak-Narbulum"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T17:02:50.795Z"
  }
}
```

## What the picture shows

Felak-Narbulum (76). The crosshair points at the green triangular leaves on the thin wooden rack. The hover label reads Bunk. The room calls for drying pipeweed, barrels and a display case.

_Read at intake on 2026-12-28 from the player's picture of the view (Codex); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The thin rack with green cones is gone from 76; leaves hang from a better rack, and the floor stays clear.
- The hover label names the thing pointed at, not "Bunk".

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1584.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Blue Mountains assessment

Room 76 at 169.1 degrees. The green cones belong to the baked drying_herbs rack. The room has no bunk in baked_props. Check the hover label separately. Retain the drying leaves from the description using a better rack, with a clear floor and space for the counter and wall lanterns.

## Independent review 2026-12-29 · 38e6029b305b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 38e6029b305b
- verdict: hold
- check: test_hand_lines_legacy.py
- source: storage/topics/bugfixing-1224b/review-independent-141.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-29 · edf4b0008ada · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: edf4b0008ada
- verdict: hold
- check: test_hand_lines_legacy.py
- source: storage/topics/bugfixing-1224b/review-independent-142.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions

The coordinator's ruling: the rejected rail-and-pots model goes from all 19 rooms that laid it. The words that name racks all over the shop (room 76) stay open until a better rack model exists; none was made here, so the acceptance line asking for a better rack is not met.

## Independent review 2026-12-29 · ce7601a6321a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: ce7601a6321a
- verdict: land
- check: test_rejected_drying_rail.py
- source: storage/topics/bugfixing-1224b/review-independent-143.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

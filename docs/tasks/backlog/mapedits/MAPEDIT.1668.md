---
id: "MAPEDIT.1668"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "96be711d9357f2c00c5f65d133883102"
requested_at: "2026-12-28T17:23:08Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Escape now closes the time, frame rate and ping cards"}
topic_plan: "self"
fast_check: "top_strip_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "bc9afa2ec2ec 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["top_strip_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "bc9afa2ec2ec 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1668 — time dialog wont close by pressing escape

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
  "created_at": "2026-12-28T17:23:08Z",
  "description": "time dialog wont close by pressing escape",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 121960,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 271,
      "looking_down_degrees": 37.4,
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
  "request_id": "96be711d9357f2c00c5f65d133883102",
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
    "received_at": "2026-12-28T17:23:14.723Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks roughly west (heading 271°) and tilts down about 37° from a height of about 8 units. It stands in the room Kizdin Crafts (map id 69), which is both the current and the viewed room. The room is about 26 units north of the camera.

**2. What is drawn:**
- **Ground:** Pale tan/sand-coloured floor filling the lower two-thirds of the picture, crossed by dark grey seam lines that form a grid of square tiles.
- **Walls:** Light tan stone walls rising on the left and right edges of the view.
- **Far opening:** At top centre, a wide dark gap in the far wall. Through it is a grey-blue, murky surface that may be water or a deep void (guess). The gap sits in the entrance-corridor geometry the room description mentions.
- **Props, figures, stairs, labels in the 3D view:** None visible.
- **UI overlays:** A "bug report" box at centre-bottom contains the typed text "time dialog wont close by pressing escape". On the right, a time dialog shows the date, time, dawn/dusk, moon and a months table. Its title bar shows no visible close button. A minimap sits at top right with the label "Blue Mountains".

**3. What looks wrong against the request:**
- The time dialog is open on the right side of the screen (roughly x 1545–1868, y 380–835). It has no visible close control, so the only way to close it is the key the player says fails (Escape).
- The bug report input box is still active in the centre-bottom. It has keyboard focus and may be capturing Escape, which would explain why the time dialog ignores it (guess).
- Also seen: the floor seams and wall edges are flat and plain; nothing in the 3D view looks broken or floating.

**4. Likely pieces:** The request concerns the time dialog's UI, not the map. The viewed room, Kizdin Crafts (id 69), is only the backdrop, so the map is probably not the issue. Confidence that the room is relevant is low. Confidence that the problem is the time dialog's Escape handling, with the open bug-report input as a possible cause, is moderate.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Escape now closes the time, frame rate and ping cards.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1668.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`top_strip_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: top_strip_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: top_strip_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

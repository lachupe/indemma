---
id: "MAPEDIT.1669"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "646cad3cbe5ecb8afeff412a5208289d"
requested_at: "2026-12-28T17:23:29Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The hungry, thirsty and other condition tooltips no longer name where the news came from"}
topic_plan: "self"
fast_check: "effect_bubbles_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "761561dfc10d 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["effect_bubbles_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "761561dfc10d 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1669 — from MUMEs lines is unnecessary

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
  "created_at": "2026-12-28T17:23:29Z",
  "description": "from MUMEs lines is unnecessary",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 127422,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 15.6,
      "looking_down_degrees": -4.4,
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
  "request_id": "646cad3cbe5ecb8afeff412a5208289d",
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
    "received_at": "2026-12-28T17:23:34.985Z"
  }
}
```

## What the picture shows

**View:** The camera stands south of Kizdin Crafts (map id 69, the viewed and current room) and looks north-northeast (heading 15.6°, 0 = north). It is raised slightly and tilted down about 4°, with a 72° field of view. The view runs down the room's length toward its far end.

**What is drawn:**
- **Ground:** Large flat tan flagstones with dark grout lines fill the lower half of the view. A low raised step or ledge sits at the base of the left pillar, in the near-left area.
- **Walls:** Smooth, pale sandstone walls on both sides. The left wall is partly visible at the edge of the frame. The right wall is wider and lit more evenly.
- **Pillars:** Two tall carved stone pillars stand in the middle distance, one left and one right of centre. Each has dark bands with gold accents and a wide base. A third, partly cut-off pillar stands at the far left edge.
- **Far end:** The far wall is a plain sandstone face with a recessed area in the centre. The ceiling is dark and shadowed at the top of the frame.
- **Labels in 3D view:** None.

**What looks wrong against the request:** The request says the "from MUME's lines" text is unnecessary. In the screenshot, the bottom-right status indicators show the duplicated label "Hungry (from MUME's lines)" beside the hunger and thirst icons. The label is the thing to remove. The chat log also repeats "You are hungry" and "You are thirsty" lines, and the mapedit request spam appears in the same log.

**Also seen:** The top-right minimap is small and its labels are hard to read. The 3D scene shows no obvious gaps, floating pieces, or grey slabs.

**Likely target:** The request most likely points at the "Hungry (from MUME's lines)" and "Thirsty (from MUME's lines)" status labels in the bottom-right corner. I am fairly confident (about 75%) about this. It is less likely to concern the Kizdin Crafts room geometry, which is shown only as context.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The hungry, thirsty and other condition tooltips no longer name where the news came from.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1669.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`effect_bubbles_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: effect_bubbles_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: effect_bubbles_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

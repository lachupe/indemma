---
id: "MAPEDIT.1670"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ec3837cf400431d60cd3f06144ac7ec9"
requested_at: "2026-12-28T17:23:52Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The frame rate and ping cards now show just the figures"}
topic_plan: "self"
fast_check: "top_strip_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "bc9e1fcc965d 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["top_strip_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "bc9e1fcc965d 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1670 — this ping dialog is WAY too slopy. Just print more data. with minimal text.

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
  "created_at": "2026-12-28T17:23:52Z",
  "description": "this ping dialog is WAY too slopy. Just print more data. with minimal text.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 144108,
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
  "request_id": "ec3837cf400431d60cd3f06144ac7ec9",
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
    "received_at": "2026-12-28T17:23:58.344Z"
  }
}
```

## What the picture shows

**View:** The camera looks north, turned about 16° toward the east, tilted slightly down (-4.4°), with a 72° field of view. It stands at display position (29, -8.06, 24), roughly 26 units south of the viewed room, which is Kizdin Crafts (map id 69, display position 28, -37, -2). The view is inside that room's dwarven hall.

**What is drawn:**
- **Ahead (north):** A wide tan-sandstone hall. The centre wall is plain, flanked by two tall columns with dark brown-gold bands and capitals. Their bases sit on a raised dark-stone plinth.
- **Left (west, near):** A thinner column and a pale stone block wall stepping back.
- **Right (east):** Smooth tan walls and a second pillar.
- **Floor:** Large grey-tan flagstones with dark cracks. A low raised step or ledge lies in the foreground, left of centre.
- **Ceiling:** Dark and shadowed, with a sloped stone soffit.
- **Overlay (2D UI, not map):** A centre-bottom "bug report" box with a text field, and a large top-right tooltip. The tooltip is a multi-line FPS and frame-timing readout with long explanatory sentences.

**What looks wrong against the request:**
- The request is about the ping/bug report dialog. The text in the box ("oo slopy. Just print more data. with minimal text.") is the user's wording, and the dialog itself is a single bordered input with a close button, centre-bottom.
- The verbose explanatory text sits in the top-right tooltip. This is the "slopy" part the request means: it explains every number instead of showing data. The request wants that trimmed to data only.
- Also seen: none in the room geometry that the request mentions. The 3D hall shows no obvious gaps or floating pieces.

**Likely target:** The UI tooltip and bug report dialog, not the map. I am fairly sure of this from the screen. The map itself is unlikely to be the subject of the request. Kizdin Crafts (69) is the only captured room and is most likely just the viewed context, low confidence.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The frame rate and ping cards now show just the figures.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1670.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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

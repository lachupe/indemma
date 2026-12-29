---
id: "MAPEDIT.1648"
kind: "mapedit"
status: "needs-verification"
priority: "P0"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3e1d117014c95355924f1b80cba96dcc"
requested_at: "2026-12-29T15:29:38Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The player's frame rendered with the line on green, orange and red bars"}
topic_plan: "self"
fast_check: "unit_frame_smoke"
deep_check: "wimpy_bar_smoke"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40"]
landed: "6c67347e1f93 2026-12-29"
landed_work: "f81f27f04ea5"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "f81f27f04ea5", "verdict": "land", "check": ["status_line_smoke"], "remaining": "With a wimpy between about 40 and 60 percent the line runs under the figures and only the head's top stays bright", "source": "<storage>/tmp/hardening/review-1648.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "6c67347e1f93 2026-12-29"}
stage: "shots"
stage_note: "landed 2026-12-29; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: the rest of the work: With a wimpy between about 40 and 60 percent the line runs under the figures and only the head's top stays bright; the picture check (the request stores a camera)"
---

# MAPEDIT.1648 — the wimpy line on the HP bar is not very visible. I also do not like the colour that much.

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
  "created_at": "2026-12-29T15:29:38Z",
  "description": "the wimpy line on the HP bar is not very visible. I also do not like the colour that much.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 176312,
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
  "request_id": "3e1d117014c95355924f1b80cba96dcc",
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
    "received_at": "2026-12-29T15:29:45.458Z"
  }
}
```

## What the picture shows

**View:** The camera is at (-445, 26.25, 1256.81), looking north (heading 0) and tilted about 46° down, at a height of about 26. The player stands in the Halls of Awaiting (map id 18053), which is the viewed and current room. The player is at the centre of the view, with a teal selection ring under the figure.

**What is drawn:**
- **Ground:** Large cobbled paving in light tan and grey, running from the lower half up to the top. The paving is lit warm near the centre.
- **Walls:** Grey stone walls run along the top of the view and along the right side. A tall white/pale stone pillar stands at the left edge, and another pale pillar stands at the right-centre edge.
- **Props:** On the right, a darker grey paved area holds a small pit with green shrubbery.
- **Figures:** Only the player's own figure is visible.
- **Labels:** No 3D labels. The room name and exits appear only in the 2D interface panel.

**What looks wrong against the request:**
- **Wimpy line on the HP bar (top-left, next to "374/394"):** The request says it is not very visible. In the picture I cannot clearly identify a separate wimpy marker. The green HP bar has faint darker dividers and a dim unfilled end, so the marker is probably blending into the bar. The chat log confirms "Wimpy set to: 78", so the line should sit at 78% of the bar.
- **Colour:** The request dislikes the colour. The marker is hard to pick out against the green and dark segments, so its colour is likely a low-contrast tone close to the bar colour. I cannot read its exact hue from the screenshot.
- **Also seen:** A bug report text box is open at the bottom centre, partly covering the chat area. This is unrelated to the wimpy line.

**Likely target:** The request concerns the client's HP bar UI, not map geometry. The most relevant captured piece is the Halls of Awaiting (18053), but only as the current room. I am fairly sure the target is the HP-bar wimpy marker, though I am only moderately confident that it is the thin divider at the bar's lower right area, since it is hard to read in the image.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The wimpy line on the health bar is seen at a glance on every colour of the bar, in a colour of its own.
- It covers neither the figures nor the character's name.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1648.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

The user, 2026-12-29, on this ticket: "Oh, especially the last ticket" and "Without that one fixed we do not deploy release". Release blocker; the coordinator was told on the board.

## Independent review 2026-12-29 · f81f27f04ea5 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: f81f27f04ea5
- verdict: land
- check: status_line_smoke
- remaining: With a wimpy between about 40 and 60 percent the line runs under the figures and only the head's top stays bright
- source: <storage>/tmp/hardening/review-1648.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

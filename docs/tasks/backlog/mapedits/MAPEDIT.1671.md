---
id: "MAPEDIT.1671"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "69583677ac0e47dea1dd3b8fa7f6759e"
requested_at: "2026-12-28T17:24:10Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1670"
---

# MAPEDIT.1671 — same about ping. Just most crucial info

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
  "created_at": "2026-12-28T17:24:10Z",
  "description": "same about ping. Just most crucial info",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 136152,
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
  "request_id": "69583677ac0e47dea1dd3b8fa7f6759e",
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
    "received_at": "2026-12-28T17:24:16.271Z"
  }
}
```

## What the picture shows

**View:** The camera stands inside the room, looking roughly north (heading 15.6°, slightly east of north), with a slight downward tilt (-4.4°) and a low, near eye-level height. The viewed and current room is Kizdin Crafts (map id 69).

**What is drawn:**
- **Ground:** Large grey-brown flagstones with dark mortar lines cover the floor. A raised stone step or low dais sits near the lower-left of the view.
- **Walls:** Sandy tan stone on the left and right sides. The far wall is a flat, recessed stone panel with faint block lines.
- **Pillars:** Two tall, square pillars stand forward of the side walls, with dark bands and gold trim. The left pillar has a small diamond ornament. Both have square bases.
- **Ceiling:** Dark, shadowy, with a pale band of stone above the pillars. Exits are not visible in this view.
- **Figures, water, labels in 3D:** None are visible.
- **UI overlay (not 3D):** A translucent text panel in the top-left gives the room description and exits (west, down). A large tooltip in the top-right explains ping: average 29 ms, 0% loss, host mume.org (TLS). A "bug report" box sits in the centre with the text "same about ping. Just most crucial info". A minimap is at the top right.

**What looks wrong against the request:** The request concerns the ping readout and asks for only the most crucial information about it. The 3D geometry itself shows nothing contradicting the request. The issue is the ping tooltip covering the top-right corner, which is a UI matter rather than a map one.

**Also seen:** The map-edit log in the lower-left shows several "mapedit request" and "picture ... sent" lines, which are chat-log entries rather than map faults. No gaps, floating pieces, or stray arrows are visible in the 3D view.

**Likely target:** The request most likely points at the ping tooltip (top right), not at a room. Kizdin Crafts (map id 69) is the only captured room and the viewed room, but its geometry seems unrelated to the request. Confidence that the request concerns the room is low (about 20%). Confidence that it concerns the ping display is high.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The frame rate and ping cards now show just the figures.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1671.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1670

The same ping dialog

## Validation

`link_quality_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

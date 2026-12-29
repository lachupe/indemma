---
id: "MAPEDIT.1734"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c7ea487e29e71d8e53dc8c690f305476"
requested_at: "2026-12-29T01:11:40Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2252"
---

# MAPEDIT.1734 — or rather the landing in the cave, when you come from below. but then there is also no exit down. An

## Request and captured context

```json
{
  "context": {
    "current_room": "4020",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4020"
  },
  "created_at": "2026-12-29T01:11:40Z",
  "description": "or rather the landing in the cave, when you come from below. but then there is also no exit down. And no water flowing",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 167338,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 180,
      "looking_down_degrees": 47.6,
      "position": [
        3005,
        26.23,
        -403.14
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "c7ea487e29e71d8e53dc8c690f305476",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -11
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          214,
          -11,
          1
        ]
      },
      "key": "mume:10465586",
      "map_id": "4020",
      "mmapper_cell": [
        214,
        -11,
        0
      ],
      "name": "A Low, Damp Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:11:46.738Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks south (heading 180), tilted about 48° down, with a 40° field of view. It stands above the viewed room, 4020 "A Low, Damp Tunnel", which is also the current room. The ground fills most of the frame.

**2. What is drawn:**
- **Ground:** Rough, uneven rock floor in brown-orange, lit warmly in the centre-left and darker grey-brown toward the edges. A raised rock shelf or step runs through the middle.
- **Walls:** Large dark rock masses rise at the top of the frame and along the right side. A dark overhang sits at top left.
- **Centre-bottom:** A small dark patch with a teal ring marker, probably the selection indicator, plus a small light spot.
- **Water:** None visible. No stream, no grating, no pond.
- **Down opening:** None drawn in the floor or walls. No hole, stairs or ramp.
- **Labels:** No readable labels in the 3D view. The minimap top right shows the area around Fornost with a white position dot.

**3. What looks wrong against the request:**
- **Down exit:** The request says there is no exit down when arriving from below. The room data lists "[down]" among the exits, but the 3D floor shows no opening, so the down exit is not drawn. The bracketed exit in the text may also be the cause.
- **Water:** The room text says a small stream flows at your feet from a rusted grating at the eastern end. The picture shows no water and no grating at the east end. The request says no water flowing, which matches the picture.

**Also seen:** The chat log is a list of mapedit tickets, not part of the scene. The minimap and text panel show nothing broken. The floor shows no obvious gaps or floating pieces, but the eastern end is outside the frame.

**4. Likely target:** Room 4020, "A Low, Damp Tunnel" (map id 4020, key mume:10465586). I am confident about the room. Whether the fault is a missing down exit or a missing water feature is a guess; the picture supports both missing.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1734.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2252

The same report of the user, already built there and handed over for the bake of 29 December

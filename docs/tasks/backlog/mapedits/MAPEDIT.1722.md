---
id: "MAPEDIT.1722"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b6eb0e2dfb5f67a54180dfcb80d203c0"
requested_at: "2026-12-29T01:04:59Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2247"
---

# MAPEDIT.1722 — this building is also not going transparent

## Request and captured context

```json
{
  "context": {
    "current_room": "11596",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11596"
  },
  "created_at": "2026-12-29T01:04:59Z",
  "description": "this building is also not going transparent",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 259160,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 18.7,
      "looking_down_degrees": 35.5,
      "position": [
        2970.53,
        14.95,
        2537.01
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "b6eb0e2dfb5f67a54180dfcb80d203c0",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
          -192
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          212,
          -192,
          -1
        ]
      },
      "key": "mume:14409953",
      "map_id": "11596",
      "mmapper_cell": [
        217,
        -200,
        0
      ],
      "name": "The Greyflood"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:05:05.529Z"
  }
}
```

## What the picture shows

**View:** The camera stands at about (2971, 15, 2537) and looks north-northeast (heading 18.7°, 0 = north, 90 = east), tilted down about 35.5° with a 40° field of view. It is low, roughly one storey up. The viewed room is The Greyflood (map id 11596), the current room. Its description says it is a river room with exits east and west. The request is a bug report typed into the "bug report" box.

**What is drawn:**
- **Ground:** Most of the frame is a large grey-brown flagstone or cobble surface, lit by daylight, running diagonally from lower-left to upper-right. It fills the centre and right side. No water is visible on it, even though the room text describes a river.
- **Left edge:** A dark, near-vertical grey wall runs from the top-left down toward the middle-left. It is solid and dark, with no visible fade or see-through. It is the most likely candidate for the "building".
- **Upper-left corner:** A pale tan or sandy patch sits beyond the dark wall.
- **Figures, doors, stairs, props:** None clearly visible.
- **Labels:** The top-left shows the room name and text. The top-right shows a minimap with room names.
- **Top-right overlay:** The minimap is open, with a blue highlighted area.

**What looks wrong against the request:** The request says a building is "also not going transparent". The dark wall on the left looks opaque, which matches the complaint. I cannot confirm from the picture that it is a building rather than a cliff or bank edge. The wall is cut off by the frame, so its full extent is unknown.

**Also seen:** The flagstones look flat and continuous, with no obvious gaps or floating pieces. The river itself is not visibly rendered, which could be a separate problem.

**Likely target:** The Greyflood (11596) is the only captured room. I am fairly confident (about 70%) that it is the relevant room. The dark wall at the left edge is the likely piece the request means, but I am only moderately sure (about 50%) that it is a building wall rather than terrain.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1722.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2247

One cause: what stands between camera and player; the room is named in a note there

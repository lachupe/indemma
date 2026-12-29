---
id: "MAPEDIT.1735"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b45f9e2772b0728f6238cc6787a8e11a"
requested_at: "2026-12-29T01:12:38Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2247"
---

# MAPEDIT.1735 — the wall is not transparent either

## Request and captured context

```json
{
  "context": {
    "current_room": "3856",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3856"
  },
  "created_at": "2026-12-29T01:12:38Z",
  "description": "the wall is not transparent either",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 233648,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 358.9,
      "looking_down_degrees": 26.9,
      "position": [
        3072.6,
        15.98,
        -337.92
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "b45f9e2772b0728f6238cc6787a8e11a",
  "rooms": [
    {
      "authored": {
        "centre": [
          218,
          -12
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          218,
          -12,
          0
        ]
      },
      "key": "mume:677927",
      "map_id": "3856",
      "mmapper_cell": [
        218,
        -13,
        0
      ],
      "name": "The Exercise Yard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:12:44.826Z"
  }
}
```

## What the picture shows

**View:** The camera stands in the south part of The Exercise Yard (map id 3856, the viewed and current room) and looks north (heading about 359°). It is raised about 16 units and tilted down about 27°, with a 40° field of view.

**What is drawn:**
- **Foreground (south, near):** Pale grey-beige cobblestone ground. A thick, opaque stone wall with block courses runs across the lower third of the picture, left to right. It hides the yard behind it.
- **Ahead (north, far):** A two-storey red-brick building with a small window on the upper floor and a wooden door at ground level. A plank ramp or steps lead up to the door, and a grey stone plinth sits in front of it.
- **Left (west):** A dark brick building edge and a small wooden post with a hanging sign or lantern.
- **Right (east):** A slate-roofed building wall and a thatched roof rising above it. A straw bundle or sack sits near the base of the wall.
- **Outside the room:** A green bush at the far left edge.
- **Labels:** The room name, description and exits ("north, east") appear in the upper-left text panel. The minimap is in the upper right.

**What looks wrong against the request:** The request says "the wall is not transparent either", which means the walls should be see-through like the one the user mentioned before. Here the stone wall in the foreground (south of the viewer, in front of the camera) is solid and blocks the ground behind it. The red-brick building's walls are also opaque, so the north side is also solid. The request does not give a target finish, so I can't say what the wall should become.

**Also seen:** The camera is so close to the south wall that the wall fills much of the frame. The north building's door is drawn as a plain opening with steps, and there is no sign of an exit arrow.

**Likely target:** The Exercise Yard (3856), most likely its south wall piece, since that is the wall in front of the camera. Confidence is moderate: about 70%. The request might instead refer to the building walls in the north, but those are less likely given the framing.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1735.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2247

One cause: what stands between camera and player; the room is named in a note there

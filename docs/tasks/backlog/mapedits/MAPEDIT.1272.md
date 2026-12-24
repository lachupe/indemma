---
id: "MAPEDIT.1272"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fded876464b04eeac4e76b116ac2e35e"
requested_at: "2026-11-28T00:44:00Z"
covered_by: "FIX.797"
landed: "0b5f16233bb8 2026-12-19"
visual_proof: {"landed": "0b5f16233bb8 2026-12-19", "scope": "4de517b10ea514b73bccef83578ee55ca20dc9b06580ea6d7085727ad2bef79e", "cameras": ["15125|5410.84:96.23:1868.61:0.2:26.1"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-player.png", "<keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-play-north.png", "<keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-play-west.png", "<keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-side-north.png", "<keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-side-west.png", "<keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "both asks"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session during the rounds; applied to the last round's passes under the same instruction", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1272 — now that there is a model to the north, the exit 1n. This room and room E N suggest the the building

## Request and captured context

```json
{
  "context": {
    "current_room": "15125",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15125"
  },
  "created_at": "2026-11-28T00:44:00Z",
  "description": "now that there is a model to the north, the exit 1n. This room and room E N suggest the the building does take 2 rooms space and we need another model, which will be placed into the 2 rooms.",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 195402,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.2,
      "looking_down_degrees": 26.1,
      "position": [
        5410.84,
        96.23,
        1868.61
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "fded876464b04eeac4e76b116ac2e35e",
  "rooms": [
    {
      "authored": {
        "centre": [
          364,
          -148
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          364,
          -148,
          14.1508150100708
        ]
      },
      "key": "mume:3857522",
      "map_id": "15125",
      "mmapper_cell": [
        364,
        -148,
        0
      ],
      "name": "Backyard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:44:07.499Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0.2°) from about 96 units up, tilted about 26° down. The viewed room is Backyard (map id 15125), but the screenshot does not show clearly which tile the player stands on.

**What is drawn:**
- **North-west, mid-distance (upper left):** A wooden two-storey cabin with a dark shingled roof, a stone chimney on its left, a timber-framed upper floor, and a door and small windows on its front (south-facing) side. It stands on a raised pale grey-brown ground plateau.
- **Track:** A dirt road runs from the lower left, curves past the cabin's west side and continues north-east to the back of the view.
- **Centre and east:** Olive-green grass with grey-white snow patches, and a few dark rocks. Tan and grey rock mounds rise on the right, one with a conifer on top.
- **North (top):** Grey cliffs and a small dark pond among rocks.
- **South-west (lower left):** A dark still pond with shrubs and reeds along its edge, and a bush-lined path.
- **Props and figures:** A tiny brown figure or post near the centre, a few scattered stones, and a dark circular rim at top right (possibly a pit or well).

**What looks wrong against the request:**
- The request says the cabin should span two rooms, with a second model placed into the other room. In this view the cabin's footprint appears to fill about one tile on its raised plateau. This cannot be confirmed from the image alone.
- The request mentions exit 1n (north) from this room and a room "E N". The second room is not in the captured context, so its position is unknown.

**Also seen:** The grey plateau under the cabin looks like a separate slab that extends past the building's edges on the left and front. The dark ring at top right may be a stray hole or marker.

**Which rooms:** The request most likely points at Backyard (15125), since it is the only captured room and the cabin lies north of the viewer. Confidence is moderate. The second room ("E N") is not in the context, so I cannot give its id.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Nope, still same building 1n 1w, just one room! We need a new long 2x room model.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1272.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1364 (A model a hand gives a whole cell or more is drawn small, and no building can span two rooms), and this ticket waits for it.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-player.png
- <keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-play-north.png
- <keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-play-west.png
- <keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-side-north.png
- <keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-side-west.png
- <keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1272/2026-12-24-15125-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session during the rounds; applied to the last round's passes under the same instruction. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

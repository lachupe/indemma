---
id: "MAPEDIT.1294"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "17ba4cae2c3f952b716139f85d80ef3e"
requested_at: "2026-11-28T11:15:05Z"
closed: "2026-12-02"
---

# MAPEDIT.1294 — not sure if i run the latest build. Tearing, broken connection to the "normal" room. This needs prop

## Request and captured context

```json
{
  "context": {
    "current_room": "119144",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119144"
  },
  "created_at": "2026-11-28T11:15:05Z",
  "description": "not sure if i run the latest build. Tearing, broken connection to the \"normal\" room. This needs proper fixing. In this exact case, possibly this room is still a cave??",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 33276,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 1,
      "looking_down_degrees": -19.5,
      "position": [
        5616,
        -12.66,
        1581
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "17ba4cae2c3f952b716139f85d80ef3e",
  "rooms": [
    {
      "authored": {
        "centre": [
          377,
          -134
        ],
        "frame": "space:the-troll-caves",
        "size": [
          1,
          1
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-troll-caves",
        "position": [
          377,
          -134,
          -3
        ]
      },
      "key": "mume:569466",
      "map_id": "119144",
      "mmapper_cell": [
        377,
        -134,
        0
      ],
      "name": "Shattered Forge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:15:12.286Z"
  }
}
```

## What the picture shows

**View**
The camera stands at ground-level height inside the room, looking north (heading about 1°) and tilted about 19.5° downward. The player appears to be in or looking at Shattered Forge (map id 119144), which is the only captured room.

**What is drawn**
- **Ground:** brown, uneven rock floor with a worn path running toward the centre. A rounded boulder sits right of centre, and a dark rock mound lies further right.
- **Left (west) wall:** a large, rough, dark-brown rock slab running from floor to the top edge of the view. It stands near the viewer.
- **Right (east) wall:** a similar rock slab on the right edge, also near the viewer.
- **Far (north) end:** a pale, drip-like formation hangs from the top centre. Beneath it is an opening into a darker cave passage. A few faint pale specks appear mid-passage, and two small dark shapes sit at the far left, possibly stalagmites or figures (guess).
- **Top:** a dark grey band crosses both upper corners, above the left and right walls.
- **Above:** a vaulted arch with coffered panels, the kind of ceiling seen in a built hall.
- **Bottom right:** a tan, blocky prop or box in the foreground.

**What looks wrong**
- **Ceiling mismatch:** the coffered vaulted ceiling above the cave walls does not fit a cave room. This may be the "still a cave" the request suspects, or the wrong room's geometry showing through.
- **Grey band:** the flat grey strips at the top of the left and right walls look like a floating or unfinished piece. They may be the tearing the request describes.
- **Tan block:** the foreground block looks clipped or misplaced, and it is not clearly part of the room.
- **Also seen:** no clear doorway or exit is visible toward the "normal" room. The far opening leads into darker cave, which may be the broken connection.

**Likely target**
- Shattered Forge (119144, key mume:569466), most likely. Confidence: high that this is the viewed room. Confidence: low on which exact piece (ceiling, grey strips or exit) causes the tear, since the picture alone does not show the connecting room.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1294.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

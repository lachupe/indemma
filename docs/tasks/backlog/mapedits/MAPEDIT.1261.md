---
id: "MAPEDIT.1261"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e065f6f37416b6b1e08d8a6bff9b06a9"
requested_at: "2026-11-28T00:27:12Z"
stage: "fixing"
stage_note: "acceptance 2026-12-01: broken, see the record"
---

# MAPEDIT.1261 — opening or tearing in cave lid - by design?

## Request and captured context

```json
{
  "context": {
    "current_room": "118902",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118902"
  },
  "created_at": "2026-11-28T00:27:12Z",
  "description": "opening or tearing in cave lid - by design?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 29086,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 185.6,
      "looking_down_degrees": -27.1,
      "position": [
        5646,
        -12.39,
        1432
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "e065f6f37416b6b1e08d8a6bff9b06a9",
  "rooms": [
    {
      "authored": {
        "centre": [
          378.5,
          -124.5
        ],
        "frame": "space:the-troll-caves",
        "size": [
          2,
          2
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-troll-caves",
        "position": [
          378,
          -125,
          -3
        ]
      },
      "key": "mume:2456347",
      "map_id": "118902",
      "mmapper_cell": [
        378,
        -125,
        0
      ],
      "name": "Lofty Cavern"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:27:18.625Z"
  }
}
```

## What the picture shows

**View**

The camera stands low (height about -12.4, roughly ground level in this frame) and looks south-southwest (heading 185.6°), tilted down about 27°, with a 72° field of view. The viewed and current room is Lofty Cavern (map id 118902), at display position (378, -125, -3) in the space "the-troll-caves". The picture does not show the room's exits clearly, so the exact room position inside it is a guess.

**What is drawn**

- **Ground (bottom, south/near):** a dark brown, cracked, uneven floor across the bottom edge.
- **Left (east side of the view, far):** a large rounded rock mass with a rough brown texture, rising to the top-left.
- **Centre:** a steep, rounded rock mound or wall face in dark brown, peaking near the top middle of the frame.
- **Right (west side of the view):** a flat, dark rock face with a vertical edge near x≈930, fading into deep shadow at the far right.
- **Top:** almost entirely black. No ceiling or lid surface is visible at all.
- **Grey flat slivers (no texture):** about five pieces: two near the centre-left (around x 380–450 and x 170–270), two on the right (around x 1260–1360), and one small one at the far right edge. They look like flat, untextured faces.
- **Labels, figures, water, stairs, doors:** none visible.

**What looks wrong against the request**

The request asks about an "opening or tearing in cave lid". The picture shows:

- The upper area is empty black, so the lid is either missing in this part of the room or lies above the frame. Because the camera looks down about 27°, the frame's top edge is only a few degrees above horizontal, so a lid above the frame is possible.
- The grey slivers look like gaps where rock faces are missing and their backing or background shows through. These are the most likely "tear" in the request.

Also seen: the grey slivers, the empty black top, and the abrupt vertical edge near x≈930 look like broken or unclosed geometry rather than deliberate cave features.

**Likely target**

Lofty Cavern (118902, key mume:2456347) is the only captured room, so the request almost certainly points at it. Confidence that the tear is in this room: high. Confidence that the grey slivers are the "opening" the player means: moderate. Whether the lid tear is intentional by design cannot be judged from this picture alone.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Filed another ticket

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1261.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 118902 "Lofty Cavern" (the Ancient Broken Road, CAVERN, space the-troll-caves): the words say the ceiling is too high to see in the darkness; a stone door south, stairs up.
- A high dark ceiling is by design; an opening or tear in the lid is not. Commit ab809b67e3 (FIX.796 step 3, "the lid no longer tears") names this ticket and room: walls, floor and ceiling now share one outline.
- FIX.796 is needs-verification, so a fresh picture is still wanted there; no picture checked by me.

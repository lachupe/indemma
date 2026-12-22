---
id: "MAPEDIT.1313"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5a79e596e628628723cea18395ce371f"
requested_at: "2026-11-28T12:17:33Z"
superseded_by: "MAPEDIT.1394"
closed: "2026-12-08"
---

# MAPEDIT.1313 — why is only THIS room with the somehow flowing water and others are just bluish? Why is water like t

## Request and captured context

```json
{
  "context": {
    "current_room": "11595",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11595"
  },
  "created_at": "2026-11-28T12:17:33Z",
  "description": "why is only THIS room with the somehow flowing water and others are just bluish? Why is water like this in instances?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 70440,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.4,
      "looking_down_degrees": 49.7,
      "position": [
        2993.56,
        38,
        2543.66
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "5a79e596e628628723cea18395ce371f",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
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
          213,
          -192,
          -1
        ]
      },
      "key": "mume:1187936",
      "map_id": "11595",
      "mmapper_cell": [
        218,
        -200,
        0
      ],
      "name": "Under the Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T12:17:39.569Z"
  }
}
```

## What the picture shows

**View:** The camera is high (y 38) and tilted about 50° down, looking almost due north (heading 2.4°). The viewed room is 11595, "Under the Bridge", which sits at the centre of the picture. No other rooms are captured, so the neighbouring tiles are not identified.

**What is drawn (relative to the viewed room):**
- **Centre (viewed room):** A dark, grey-green water tile with light streaks that look like animated flow. Its north and south edges are grass banks, with rocks along the northern bank. Near the middle is a small cyan ring marker and a small white arrow pointing down on the north bank.
- **West:** Flat teal-blue water, with rocks on the north and south shores and a small stone step block at the far left.
- **East:** Flat teal-blue water, with rocks on the shores. Further east is a stone wall with battlements, then a brown plank bridge deck with a stone building beyond it.
- **North (far):** Plain olive ground with thin orange and black outline lines marking tile borders.
- **South-east (near):** A thatched, timber-framed house. Rocks line the south shore.
- **Labels:** None visible.

**What looks wrong against the request:**
- The request asks why only this room has flowing water. In the picture, the centre tile (11595) uses a different water material (dark, streaked, animated-looking) from the flat teal water on both sides. That is the difference the user sees.
- The centre tile's water sits between grass banks, while the neighbouring water has no banks on the same line. This is consistent with a separate water type being assigned to this room alone.

**Also seen:**
- Thin orange and black border lines and a faint dotted vertical line at the north-west, probably room outlines or debug markers.
- The white arrow on the north bank may be a direction or exit marker.
- The centre tile's south edge ends in a hard horizontal line.

**Likely target (guess):** Room 11595 "Under the Bridge" (mume:1187936). I am fairly confident about the room, since it is the viewed and only captured room. I am less sure whether the flowing texture is the intended water type or a leftover instance or overlay effect. The data cannot confirm that.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> same. FABLE LIST

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1313.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-08 by MAPEDIT.1394

A fresh request on the same room (MAPEDIT.1394, 2026-12-08) carries its ask; the page shows the new one only (FIX.791 step 6).

---
id: "MAPEDIT.1362"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9ec03830e32e17887624477dd600edf7"
requested_at: "2026-12-05T01:20:05Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1362 — This is a strange bug. West for sure has no door. None at all. The western room confirms it. Either 

## Request and captured context

```json
{
  "context": {
    "current_room": "6919",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6919"
  },
  "created_at": "2026-12-05T01:20:05Z",
  "description": "This is a strange bug. West for sure has no door. None at all. The western room confirms it. Either a map has a bug or the map reading has a bug. THis is important to check",
  "kind": "change",
  "map": {
    "name": "map.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "map.xml"
  },
  "picture": {
    "bytes": 136906,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.4,
      "looking_down_degrees": 37,
      "position": [
        5020.93,
        8.18,
        569.91
      ]
    },
    "format": "webp",
    "height": 939,
    "width": 1669
  },
  "request_id": "9ec03830e32e17887624477dd600edf7",
  "rooms": [
    {
      "authored": {
        "centre": [
          340,
          -70
        ],
        "frame": "space:entrance-to-a-dreadful-cave",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:entrance-to-a-dreadful-cave",
        "position": [
          340,
          -70,
          0
        ]
      },
      "key": "mume:5120948",
      "map_id": "6919",
      "mmapper_cell": [
        340,
        -70,
        0
      ],
      "name": "Sinister-looking Cave"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.0.1",
    "world_key": "",
    "received_at": "2026-12-05T01:20:12.378Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading about 0°) from above and in front of the room, tilted down about 37°, with a 40° field of view. It appears to stand inside the viewed room, 6919 "Sinister-looking Cave," which is the only captured room. The player's character stands near the centre of the picture.

**What is drawn:**
- **Ground:** Open, flat, beige-brown packed earth or stone, darker and shadowed in the centre and lighter toward the right. Small dark pebbles lie near the centre-left.
- **North (far, top):** A high, curved rock wall with a dark round cavity or tunnel mouth at the centre-right of the wall. Rock ledges sit above it.
- **West (left, near):** A dark, tall rock pillar or slab standing on the ground, with a shadow cast to its right. No door or opening is visible on this side.
- **East (right):** A wooden post with a red-orange sign or banner on top. A tall thin pole rises from the right edge toward the top of the picture. A small yellow arrow "↑" is drawn on the ground at the foot of the post.
- **Labels:** An orange floating label reads "CLIMB ▲" on the right.
- **South (near, bottom):** A cluster of pale stalagmite-like rocks at the bottom centre, and a rock outcrop at the bottom-left edge.
- **Figure:** The player character, with orange hair and dark clothing, stands at the centre with a cyan crescent ring under its feet, probably a selection or cursor marker.

**What looks wrong against the request:**
- The request says the west side has no door. The picture agrees: the west side shows only the rock pillar, with no door there.
- The arrow and "CLIMB ▲" label on the east side suggest an up-direction exit marker, not a horizontal one. This may be the map overlay drawing an exit in the wrong place or direction, but the picture alone cannot prove it.

**Also seen:** The arrow on the ground stands in for an exit. The round dark cavity on the north wall is not clearly tied to any exit label.

**Likely subject:** Room 6919 "Sinister-looking Cave" (mume:5120948). I am fairly confident (about 75%) it is the room the request is about. The western neighbour is not captured, so I cannot name it or its id.

_Read at intake on 2026-12-05 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1362.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Decisions and evidence

- 2026-12-05, Bake reshaping: the map has exitflag DOOR + doorflag HIDDEN on 6919 west, and no door on the way back (116313 east); the edge bake draws a door when either face says so (EdgeWays.door()). Map-wide 56 sides carry a door flag on one face only (21 hidden). Audit of the exit reading: storage `exits-audit/FINDINGS.md`.

## Status 2026-12-23

Checked in the baked data of today: it looks met. the premise 'map has a hidden door' is stale: FIX.928 (f37f704791, 2026-12-16) removed it; map text shows plain exit west, ways show open Owed: a picture after the next bake (guard tests/test_exit_rule.py. If a question is still wanted: close it as done (recommended)?).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

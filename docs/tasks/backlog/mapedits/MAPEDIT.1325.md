---
id: "MAPEDIT.1325"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d2712727d0391267492f5f1eab84793d"
requested_at: "2026-12-01T22:43:50Z"
implementers: ["7efc2913-f89c-4ce1-85a8-acf7a77cad71", "mapedit-1325"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1325 — western room needs to block exitns north and south. This is an instance icon, it has to take care of

## Request and captured context

```json
{
  "context": {
    "current_room": "13143",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13143"
  },
  "created_at": "2026-12-01T22:43:50Z",
  "description": "western room needs to block exitns north and south. This is an instance icon, it has to take care of the sides",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 141264,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 6.3,
      "looking_down_degrees": 38.9,
      "position": [
        4826.87,
        44.37,
        2187.63
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "d2712727d0391267492f5f1eab84793d",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -169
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
          328,
          -169,
          1.24830162525177
        ]
      },
      "key": "mume:3736581",
      "map_id": "13143",
      "mmapper_cell": [
        328,
        -169,
        0
      ],
      "name": "Rough Field"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T22:44:01.588Z"
  }
}
```

## What the picture shows

**View:** The camera is high and behind the scene, looking north (heading 6.3°, almost straight north) and tilted down about 39° with a 40° field of view. The viewed room is 13143, "Rough Field". The player marker, a small figure with a cyan ring, stands near the centre of the picture, in the open grass.

**What is drawn:**
- **Ground:** olive-green grass with darker patches and pale dirt paths. Pale thin lines form a grid of roads running north-south and east-west.
- **West/left:** a large grey round stone tower with a snowy white cap and a small window, at mid-left and close to the viewer. Rocks and boulders line a path on the far left. Dense dark-green trees fill the lower-left corner.
- **South/near:** a low reddish-brown brick wall runs east-west across the bottom of the field, with two small posts or a gap near the centre.
- **East/right:** a wooden plank bridge or dock sits over a dark river that runs from top-right to bottom-right. Tan rounded shrubs line the banks. A low brick wall segment runs along the north-west edge of the bridge.
- **North/far:** open grass with no wall drawn on the north side of the player's room. A stone ruin appears at the top-right corner.
- **Bottom-right:** a grey-blue band, probably a road or shadow.

**What looks wrong against the request:** The request asks that the western room block its north and south exits. In this picture, the south side of the player's room has a wall, but the north side is open grass with no wall or door. This suggests the north exit is not blocked, though that is a guess. The request also says the instance icon must handle the sides; I cannot tell from the picture whether the tower is that icon.

**Also seen:** a pale teal-grey strip at bottom-centre-left, possibly a ford or a grey slab; some shrubs and scattered rocks sit on the open ground.

**Likely target:** Room 13143, Rough Field (map id 13143). I am fairly sure of this, since it is the viewed and current room. The north exit is the most likely piece the request points at, but I am not certain.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.793 (one owner per stretch; T4 "a hold names its taker"): the side is held by a miniature, house model, gem or instance icon that does not span it, and nothing closes the rest. Fix it there, not per room; close this map edit when that ticket's verification on this room passes. Filed 2026-12-02 from the root-cause folder (storage/rootcause-2026-12-02, the doors analyst's REQ list).

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.793 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Already met in baked data, no change. 'Western room' = 12970 (13143 has all four exits). Its north (13142 south, 53 pieces) and south (12971 north, 16 pieces) sides are closed by thicket, the north also by a low wall on its west half; data/world/side_pieces.bin of 2026-12-23. Fixed by 159f2e74f8 (2026-12-02, after the request): an instance icon holds only the spans its model stands on. 13143 west is the way into the tower, not a side to block. Picture owed; views: icon-north:13142:side:south, icon-south:12971:side:north, icon-both:13143:side:west

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

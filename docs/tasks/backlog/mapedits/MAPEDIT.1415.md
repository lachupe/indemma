---
id: "MAPEDIT.1415"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "df06b349af989a8b1a1183994c19e3d8"
requested_at: "2026-12-08T22:08:43Z"
landed: "e2f9a623a9fd 2026-12-09"
asked_user: "2026-12-16 e2f9a623a9fd 0a1f4a3baa9c96b9 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
branch: "fix/sea-on-rivers"
---

# MAPEDIT.1415 — i guess we need ambient for the normal river, right now a sea ambient is used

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
  "created_at": "2026-12-08T22:08:43Z",
  "description": "i guess we need ambient for the normal river, right now a sea ambient is used",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 205992,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 291.9,
      "looking_down_degrees": 32.4,
      "position": [
        3023.01,
        17.3,
        2524.46
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "df06b349af989a8b1a1183994c19e3d8",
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
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T22:08:54.487Z"
  }
}
```

## What the picture shows

**View:** The camera is high and looks northwest-ish (heading 291.9°, between west and north), tilted about 32° down, with a 40° field of view. The viewed room is 11595 "Under the Bridge". The camera position (about 3023, 2524) does not obviously match the room's display position (213, -192), so I can't confirm the camera's relation to the room from numbers alone. The bridge-like deck in the picture suggests the view is centred on the room.

**What is drawn:**
- **Centre-left:** A dark teal water channel runs from the top middle toward the bottom, with a wooden grate or plank cover in it marked by a small blue arrow.
- **Centre-left, lower:** A dark slab crosses the channel near the middle, probably the bridge deck.
- **Centre:** A second grate sits on the grey-brown cobbled pavement, with a blue arrow. A small dark figure or prop lies beside it.
- **Right of centre:** A grey stone arch with a boulder on top, next to an orange-brown (terracotta) wall running along the channel's right side.
- **Right edge:** Rounded boulders line the water's edge, with a transparent glass railing above a black wall.
- **Top right:** A building with cream panels and a dark roof.
- **Top left and top centre:** Black, untextured-looking walls, a building with a door, and pale steps leading up beside the water.
- **Bottom right:** A larger water pool, also dark teal, bordered by boulders.

**What looks wrong against the request:** The request says the normal river should use river ambient instead of sea ambient. The picture shows no ambient setting, and nothing in it is labelled sea or river. The water is a narrow channel plus a pool, which fits a river better than open sea, but this is only an impression.

**Also seen:**
- Black walls with no visible texture, and some grey translucent slabs near the bottom left and along the right railing.
- The blue arrows over the grates look like exit or flow markers.
- The dark shape on the pavement may be a stray prop or creature.

**Likely target:** Room 11595 "Under the Bridge" (map id 11595, key mume:1187936). I am fairly confident about the room, because it is the viewed room and the bridge and channel fit its name. I am less sure whether the request means the whole water area or just this room's water.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1415.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

---
id: "MAPEDIT.1396"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8afc76b67de638ae4eebdc0519b63e75"
requested_at: "2026-12-08T21:36:01Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 52605b136df2807a the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1396 — north has a door. possibly secret, i dont remember

## Request and captured context

```json
{
  "context": {
    "current_room": "8567",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8567"
  },
  "created_at": "2026-12-08T21:36:01Z",
  "description": "north has a door. possibly secret, i dont remember",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 206298,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 336.6,
      "looking_down_degrees": 6.8,
      "position": [
        6816,
        75.21,
        223.68
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "8afc76b67de638ae4eebdc0519b63e75",
  "rooms": [
    {
      "authored": {
        "centre": [
          452,
          -49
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
          452,
          -49,
          16.012228012085
        ]
      },
      "key": "mume:8635837",
      "map_id": "8567",
      "mmapper_cell": [
        452,
        -49,
        0
      ],
      "name": "Dried Out Lake"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:36:12.137Z"
  }
}
```

## What the picture shows

**View:** The camera is at about (6816, 75.2, 223.7), looking north-northwest (heading 336.6°) and tilted down about 7°, with a 72° field of view. It stands at eye level in the viewed room, Dried Out Lake (map id 8567), which is also the current room. The room's display position is (452, -49, 16).

**What is drawn:**
- **Ahead (north-northwest, slightly right of centre):** A dark rectangular opening in a grey, vertically striated rock wall. It has no door panel, frame, or hinges visible. Its interior is black, so it reads as an open passage or cave mouth.
- **Above the opening:** Large blocky olive-tan rock pillars or a boulder overhang lean over it.
- **Left:** A tan, cracked rock outcrop with a dark hollow beneath it. Two small flat olive slabs lie on the ground nearby.
- **Right:** A sloped bank of grey gravel and pale sand rises toward the right edge.
- **Ground:** Pale grey gravel with tan sandy patches across the floor. A low grey step or ledge sits just in front of the opening.
- **Upper middle:** Two small pale rounded rocks sit on the wall beside the opening.

**What looks wrong against the request:** The request says north has a door, possibly secret. The picture shows an open dark gap in the rock, not a door. No door panel, closed portal, or secret-door marking is visible. If a door should be there, the opening is drawn as bare passage.

**Also seen:** The gravel bank on the right and the overhanging blocks look like terrain geometry, not wall or exit errors. I see no floating or sunken pieces, though the small slabs on the left are ambiguous.

**Likely target:** The north opening in room 8567 (Dried Out Lake). Confidence that this is the referenced spot is moderately high, since the view is aimed roughly north and the opening sits in the room's far wall. Confidence that it is a door rather than an open passage is low, because the picture shows no door.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1396.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

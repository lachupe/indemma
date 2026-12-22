---
id: "MAPEDIT.1300"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "375374360d103afaa8362a63b31a23df"
requested_at: "2026-11-28T11:40:26Z"
closed: "2026-12-02"
---

# MAPEDIT.1300 — when i leave this trunk instance (going east from the instance), i end up in the trunk icon. I would

## Request and captured context

```json
{
  "context": {
    "current_room": "12075",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12075"
  },
  "created_at": "2026-11-28T11:40:26Z",
  "description": "when i leave this trunk instance (going east from the instance), i end up in the trunk icon. I would prefer to move the trunk more to the west. like middle between the rooms. And make the landing zone playable area for the player a bit smaller in the room",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 284402,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 358.4,
      "looking_down_degrees": 45,
      "position": [
        3547.73,
        26.07,
        2099.89
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "375374360d103afaa8362a63b31a23df",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -165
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
          248,
          -165,
          1.03940212726593
        ]
      },
      "key": "mume:4823071",
      "map_id": "12075",
      "mmapper_cell": [
        248,
        -165,
        0
      ],
      "name": "At a Huge Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T11:40:41.107Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks roughly north (heading 358.4°), tilted about 45° down, from a high vantage point. The viewed room is "At a Huge Tree" (map id 12075), which is also the current room. The player is not visible.

**2. What is drawn:**
- **Ground:** Green grass with a faint pale grid line marking the room tile. One line runs near horizontal across the view at about a third of the way down, and another near the bottom edge. A faint vertical line runs from the top centre down toward the lower left. Scattered flowers sit at the bottom edge.
- **Central trunk:** A large, dark, root-flared tree trunk stands near the middle of the tile, slightly above the centre of the view. Its base sits on the grass around the middle of the frame. Its top is faded and semi-transparent, with a reddish-brown patch.
- **North (far):** Tall dark trees and a dense tree line along the top edge, with a willow-like tree left of centre.
- **West (left):** A large dark shrub mass fills the lower-left corner, with a bare twisted tree at the upper left.
- **East (right):** A shrub cluster on the upper right and a dense dark shrub block on the lower right, with a gap of open grass between them toward the right edge.
- **South (near, bottom):** Dark shrubs and a fallen branch at the bottom centre.
- **Labels:** Floating 3D labels read "tangledshrubs" (upper left), "thinbranches" (upper right) and "shrub…" (right edge).

**3. What looks wrong against the request:**
- The trunk sits near the middle of the tile, not on the western side. Moving it west would place it toward the left shrub mass, midway between the western and eastern exits as requested. I cannot tell from the image where the exits are.
- The trunk's base is wide and its roots spread across much of the central grass, which may be what makes the eastward landing overlap it. The request asks for a smaller playable area around the landing spot. The open grass east of the trunk is the likely area to trim.

**Also seen:** Dithered, semi-transparent patches on the ground beside the shrubs (left-centre and right-centre) look like fading or overlapping shrub models. The trunk's upper half is also translucent.

**4. Likely target:** Room 12075 "At a Huge Tree", the only captured room. I am fairly confident (about 75%) that the trunk model in this room is the object to move. Its exact exit positions are not visible, so the precise westward offset is a guess.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Work 2026-11-28 (Cities Icons session, branch feat/minhiriath-cabin-trunk)

The trunk is a third of a cell (portal size 0.333) centred in 12076's east third (247.333,-165), so it never reaches 12075's middle third where the figure lands (spec hand_20261115_tree_trunk.json). No play-zone row needed while the middle is free. ADR 0158.

## Verdict on the s1128m pictures (2026-11-29, Cities Icons; storage/tmp/shots-s1128m/cities)

PASS, to the user. The trunk stands off the landing spot between the rooms: cities/12075-eyes270 shows it at a distance between the trees, cities/12076-eyes90 on its mound at the room's west side, the player's ground clear in front of it.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1300.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

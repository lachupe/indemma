---
id: "MAPEDIT.1360"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "731b20dd713dac6b60f24a00bcaa8828"
requested_at: "2026-12-05T01:18:12Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
visual_proof: {"landed": "65489570f3c4 2026-12-22", "scope": "3a8313cf18a189d879b61b54f7f1a9e410de64b910eac0e5ee67d5357fb0cd70", "cameras": ["6923|5039.78:25.87:705.99:359.3:33.6"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1360/2026-12-24-6923-player.png", "<keep>/finds/after-pictures/MAPEDIT.1360/2026-12-24-6923-play-north.png", "<keep>/finds/after-pictures/MAPEDIT.1360/2026-12-24-6923-side-north.png", "<keep>/finds/after-pictures/MAPEDIT.1360/2026-12-24-6923-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1360/2026-12-24-6923-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: room 6923 is now rendered as part of the cave instance of its 1n - its north side is the rock face and stone-framed passage of Very Steep Passage 119854, the lower cave room's terrain lies against its west side, and the instance's entry way is labelled 'tangle' at the north-east; the request picture showed the room alone in the void with the cave arch far off to the north (6923-side-north, 6923-player, 6923-overview, 6923-play-north)."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1360 — and this room should be part of the instance 1n of it

## Request and captured context

```json
{
  "context": {
    "current_room": "6923",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6923"
  },
  "created_at": "2026-12-05T01:18:12Z",
  "description": "and this room should be part of the instance 1n of it",
  "kind": "change",
  "map": {
    "name": "map.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "map.xml"
  },
  "picture": {
    "bytes": 174080,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 359.3,
      "looking_down_degrees": 33.6,
      "position": [
        5039.78,
        25.87,
        705.99
      ]
    },
    "format": "webp",
    "height": 939,
    "width": 1669
  },
  "request_id": "731b20dd713dac6b60f24a00bcaa8828",
  "rooms": [
    {
      "authored": {
        "centre": [
          341,
          -77
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          341,
          -77,
          0.116304397583008
        ]
      },
      "key": "mume:7042586",
      "map_id": "6923",
      "mmapper_cell": [
        341,
        -71,
        0
      ],
      "name": "Dark Dip in the Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.0.1",
    "world_key": "",
    "received_at": "2026-12-05T01:18:19.503Z"
  }
}
```

## What the picture shows

**View:** The camera looks almost straight north (heading 359.3°), tilted about 34° down, with a 40° field of view. It is high above the ground. The viewed and current room is 6923, "Dark Dip in the Valley". The player figure stands near the centre of its ground tile, marked by a cyan ring.

**What is drawn:**
- **Ground:** A pale olive-green, irregularly edged tile with grass tufts. It sits in a dark blue-grey void with grass and orange-brown shrubs scattered around it outside the room.
- **North (far):** A jagged grey rock pile on the upper-left edge of the tile. Further north, outside the tile, is a rounded grey rock with a dark cave opening.
- **West (left):** A large grey boulder just outside the left edge. A dark wooden post stands on the left edge of the tile.
- **East (right):** A tall, broken stone pillar or wall on the right edge, a pale standing stone near it, and a bushy mound on the east edge.
- **South (near):** A low, broken stone wall along the south-east, a mossy bush mound at the south edge, and a small broken wall fragment at the south-west.
- **Labels:** None are visible in the 3D view.

**What looks wrong against the request:** The request asks that this room join instance 1n. Nothing in the picture shows an instance marker or label, so the picture cannot confirm or contradict that.

**Also seen:** The tile has no visible exits, doors or stairs. Outside rocks, walls and bushes sit beyond the tile's edge, and the ruined walls seem to overlap the tile boundary.

**Likely target:** Room 6923, "Dark Dip in the Valley" (mume:7042586). I am highly confident this is the room shown, since it is the viewed and current room. The instance request itself is not visible in the picture.

_Read at intake on 2026-12-05 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1360.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Outcome 2026-12-21 (spec ready, not applied)

Both tickets name one instance, space:entrance-to-a-dreadful-cave. Spec tools/place_by_hand/mapedit_20261221_dark_dip.json on branch mapedit/1221-dark-dip adds 6923 to it, entered by 5926 down. Cells: 6923 (340,-71,0), 119854 (340,-70,0), 100838 (339,-71,-1), 116313 (339,-70,-1), 6919 (340,-70,-1), 6921 (338,-70,-1). By the Python layout every exit inside meets, except 6919 up's second target 6923 (its pair is 119854, FIX.926). The storey step lies across the stone door 6923 west / 100838 east. Not applied to the hand layer; the batch lead applies it. Unproved in Godot. Undo: drop the spec's space line and six room lines, and apply arrows.json again for 6923's old place. Visual acceptance: pending.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1360/2026-12-24-6923-player.png
- <keep>/finds/after-pictures/MAPEDIT.1360/2026-12-24-6923-play-north.png
- <keep>/finds/after-pictures/MAPEDIT.1360/2026-12-24-6923-side-north.png
- <keep>/finds/after-pictures/MAPEDIT.1360/2026-12-24-6923-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1360/2026-12-24-6923-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

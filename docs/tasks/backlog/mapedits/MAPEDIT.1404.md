---
id: "MAPEDIT.1404"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "46479367484e28d8edc0bc74b44713c9"
requested_at: "2026-12-08T21:48:19Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 aaa28b3adb7bfb75 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1404 — the cave still has some tearing. may be we should not try to connect so thin sides? may be cave shou

## Request and captured context

```json
{
  "context": {
    "current_room": "119854",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119854"
  },
  "created_at": "2026-12-08T21:48:19Z",
  "description": "the cave still has some tearing. may be we should not try to connect so thin sides? may be cave should become more solid on the connecting sides?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 168310,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 356.9,
      "looking_down_degrees": 36.4,
      "position": [
        5025.74,
        6.15,
        558.44
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "46479367484e28d8edc0bc74b44713c9",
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
        "storey": 1
      },
      "display": {
        "frame": "space:entrance-to-a-dreadful-cave",
        "position": [
          340,
          -70,
          1
        ]
      },
      "key": "mume:16723394",
      "map_id": "119854",
      "mmapper_cell": [
        341,
        -70,
        0
      ],
      "name": "Very Steep Passage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:48:34.622Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 356.9°) and tilts down about 36°, standing a few units above the floor. The viewed room is Very Steep Passage (119854), and the view is centred on a hole in its floor.

**What is drawn:**
- **Centre:** A large, roughly octagonal pit sunk into the floor. Its interior is dark, rough rock with a lighter ledge or slope on the near-left inside, and a black gap at the near (south) lip.
- **Pit rim:** A thin dark blue-grey edge runs around the top of the pit. Dark notches and small openings show along the far (north) rim.
- **Ground:** Pale grey-beige rough stone surrounds the pit on all sides and rises toward the far side. Cave walls with streaky texture fill the background, and a dark ceiling is at the top.
- **East (right of view, near the pit's right rim):** A flat olive-green slab sits on the stone, apparently floating or unattached to the floor.
- **Right edge:** A small white down-arrow symbol at about the upper right.

**What looks wrong against the request:**
- The pit in the middle of the room is the main problem. The request describes tearing at connecting sides, and the thin blue rim with the black void suggests the floor is missing or cut away at this junction, not just thin.
- The thin dark rim around the pit matches the "thin sides" the request mentions.
- The olive slab on the east side looks like a stray or unfinished piece at the connection.

**Also seen:** The down-arrow marker, which probably stands for a down exit (a guess). The olive slab and the black gaps at the pit's edge look like broken geometry.

**Likely pieces:** The request most likely points at the pit and its thin rim in room 119854 (Very Steep Passage), with the eastern olive slab as a possible connecting piece. Confidence is moderate, because the picture alone cannot confirm which side connects to which neighbour.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1404.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

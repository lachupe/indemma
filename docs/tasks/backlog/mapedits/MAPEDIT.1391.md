---
id: "MAPEDIT.1391"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "121f743d6ff0afc8ac43121bcbdb97a4"
requested_at: "2026-12-08T21:29:58Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 5a5197ec5eeb55b9 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1391 — Again, double room. sqaure slab instead or "rootdoor". dopes not open up

## Request and captured context

```json
{
  "context": {
    "current_room": "6859",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6859"
  },
  "created_at": "2026-12-08T21:29:58Z",
  "description": "Again, double room. sqaure slab instead or \"rootdoor\". dopes not open up",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 27472,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 354,
      "looking_down_degrees": 37,
      "position": [
        5347.01,
        16.34,
        99.39
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "121f743d6ff0afc8ac43121bcbdb97a4",
  "rooms": [
    {
      "authored": {
        "centre": [
          360,
          -40
        ],
        "frame": "space:the-troll-warrens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-troll-warrens",
        "position": [
          360,
          -40,
          0
        ]
      },
      "key": "mume:656490",
      "map_id": "6859",
      "mmapper_cell": [
        360,
        -40,
        0
      ],
      "name": "Hidden Burrow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:30:04.574Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north (heading 354, almost due north, slightly west) from above, tilted down about 37 degrees. It is looking into the viewed room, Hidden Burrow (map id 6859), which is also the current room. The player figure stands near the centre-bottom of the floor, marked by a cyan ring.

**2. What is drawn:**
- **Floor:** A large dark-brown, rock-textured floor forming a shallow pit. It fills most of the frame and looks wider than a single room tile.
- **North and west:** Raised rock rims or ledges bound the floor. The north rim runs across the top, and the west rim slopes down toward the lower left.
- **South:** The floor edge drops off at the bottom of the frame into darkness.
- **East (right of view):** The east side has an opening with two tall, dark, angled vertical panels standing in it. A narrower one sits left and a wider one right, with a gap between them. They look like door or slab shapes set in the wall.
- **Props and markers:** A small arrow marker with a downward arrow and a horizontal arrow sits on the floor north-east of the player. It may be an exit or direction marker.
- **Figure:** The player figure is a dark silhouette with a small light source at its feet.
- **Beyond the room:** Black void lies to the left and the far corners. Faint dashed white lines appear at the top right, upper left and right edge, probably map or edge markers rather than walls.

**3. What looks wrong against the request:** The request asks for a square slab instead of a "rootdoor" and says the doors do not open. The east opening's two angled panels are the likely "rootdoor" pieces. They look like tall, thin, angled doors rather than a flat square slab, and they do not look like they are set in a way that would open. Also seen: the floor appears wider than one room, which fits the "double room" remark. The dashed edge lines are unclear.

**4. Likely target:** Hidden Burrow, map id 6859, is the room the request points at. Confidence is high, since it is the viewed and current room. The east opening's panels are the likely "rootdoor" piece, which is a high-to-moderate confidence guess. The double-room width is a guess from the floor span.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1391.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

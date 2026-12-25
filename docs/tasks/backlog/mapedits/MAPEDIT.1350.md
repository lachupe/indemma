---
id: "MAPEDIT.1350"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "539d099184ecb8ab10321da6e2fc0724"
requested_at: "2026-12-02T22:08:25Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 de8d94bd635ae1af the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1350 — this, 1n, 1u is an instance. a tower apparentlz

## Request and captured context

```json
{
  "context": {
    "current_room": "101674",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101674"
  },
  "created_at": "2026-12-02T22:08:25Z",
  "description": "this, 1n, 1u is an instance. a tower apparentlz",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 73548,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 4.5,
      "looking_down_degrees": 36.6,
      "position": [
        7279.44,
        15.36,
        740.92
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "539d099184ecb8ab10321da6e2fc0724",
  "rooms": [
    {
      "authored": {
        "centre": [
          470,
          -81
        ],
        "frame": "space:entering-a-damp-chamber",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          481,
          -81,
          2.170978307724
        ]
      },
      "key": "mume:12811393",
      "map_id": "101674",
      "mmapper_cell": [
        470,
        -81,
        0
      ],
      "name": "Entering a Damp Chamber"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-02T23:30:05.418Z"
  }
}
```

## What the picture shows

**View:** The camera is roughly at the north-facing heading (4.5°), looking down about 37° from a height of about 15 units. It looks into the room "Entering a Damp Chamber" (map id 101674), which is both the current and the viewed room. The player's figure stands near the bottom centre, marked with a green ring.

**What is drawn:**
- **Ground:** a large flat sandy-tan floor, lit warmly in the centre and darker toward the edges. A thin dashed white line crosses the floor, and a small brown crate or block sits near the centre.
- **Far (north) side:** a wooden palisade with plank panels and cross-braced gates, roughly two gate sections wide.
- **Left (west) side:** a stone wall with a broken or open section, and a dark recessed doorway or passage at the lower left. Stone sits on top of the wall.
- **Right (east) side:** a tall stone wall running down toward the viewer. A figure stands in an opening in it. Beyond the wall is a dark lake with boulders and grass.
- **Near (south) side:** a lit torch or brazier on a stand at the lower right. Translucent grey slabs and pillar-like shapes hang below the floor edge, and a faint frame sits around the player.
- **Outside:** grassy, rocky terrain with a white arrow marker on the floor near the east side.

**What looks wrong against the request:** The request says the tower is 1 north and 1 up. The picture shows no staircase, ramp, or upward exit in this room, and no tower above it. The floor reads as ground level, and the walls are low. The "up" link is not visible here.

**Also seen:**
- Translucent grey slabs and boxes along the south and west edges look like floating or ghost geometry.
- A white arrow marker stands on the floor near the east wall.
- The dashed line across the floor and the crate may be stray overlay markings.

**Likely target:** Room 101674, "Entering a Damp Chamber". I am fairly confident (about 70%) because it is the only captured room and the viewed room. The translucent slabs at the south edge are the most likely pieces the request refers to, but this is a guess.

_Read at intake on 2026-12-03 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1350.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): retake: clause 1 is visible - room 101674 is now rendered as one instance with its neighbours: the red double door in 101674's north wall opens onto the furnished floor of 101675 (101674-player, 101674-close, 101674-up, 101674-overview), and the wooden ceiling with the ladder and white up-arrow marks the way up to 101676 (101674-side-north, 101674-close, 101674-player). But no picture shows a tower: 101674-up is only a far view of room 101674 with nothing standing above it, and neither the watchtower room 101676 (up from 101674) nor the tower the instance is drawn as at its entrance (room 101581 north) appears in any picture.
Missing view: room 101676 (A Crude Watchtower), the room 1 up from 101674, eye height inside it and/or from outside showing the tower above 101674 (or the tower icon at the instance entrance, room 101581 north)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

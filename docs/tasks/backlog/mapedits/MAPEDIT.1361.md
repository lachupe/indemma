---
id: "MAPEDIT.1361"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ea7f95adbdfaf4fbfe12e9f74a9ba42e"
requested_at: "2026-12-05T01:19:04Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1361 — exit west has no wall around the door

## Request and captured context

```json
{
  "context": {
    "current_room": "116313",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116313"
  },
  "created_at": "2026-12-05T01:19:04Z",
  "description": "exit west has no wall around the door",
  "kind": "change",
  "map": {
    "name": "map.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "map.xml"
  },
  "picture": {
    "bytes": 67318,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 287.9,
      "looking_down_degrees": 14.3,
      "position": [
        5022.45,
        3.77,
        563.69
      ]
    },
    "format": "webp",
    "height": 939,
    "width": 1669
  },
  "request_id": "ea7f95adbdfaf4fbfe12e9f74a9ba42e",
  "rooms": [
    {
      "authored": {
        "centre": [
          339,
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
          339,
          -70,
          0
        ]
      },
      "key": "mume:16376502",
      "map_id": "116313",
      "mmapper_cell": [
        339,
        -70,
        0
      ],
      "name": "Dreadful Cave"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.0.1",
    "world_key": "",
    "received_at": "2026-12-05T01:19:11.315Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands in the Dreadful Cave (map id 116313, the viewed and current room) at about 3.8 units height. It looks west-northwest (heading 287.9°, about 18° north of west) and tilts down about 14°. The player figure stands centre-foreground, with a cyan ring under its feet.

**2. What is drawn:**
- **Ground:** Brown-grey dirt floor with small dark pebbles, lit warmly around the player.
- **Ceiling:** Dark brown rock overhead, with a band of stalactites hanging from the top centre-left.
- **Walls:** Rough, streaked brown rock on the right (north-side, nearer the camera) and a dark, shadowed rock mass on the left.
- **Foreground right:** A large dark grey rock slab, roughly the height of the player's head, standing on the floor.
- **Far centre (west-northwest):** A tall, flat, beige-grey rectangular panel with a darker vertical opening behind it. It stands free, with no visible rock wall framing its sides.
- **Props at its base:** Two grey-green boulders and a pale grey rock mound, plus a small spike to the left.
- **Labels:** "rock" is drawn over the boulder area. A second faint label near the top right is hard to read.

**3. What looks wrong against the request** ("exit west has no wall around the door"):
- The beige panel at the far centre is most likely the west exit's door or wall piece. It has no rock or wall surrounding it on either side, so the doorway looks unframed. Ideally the panel should sit inside a wall section that matches the surrounding cave wall.
- Also seen: the dark foreground slab is not clearly tied to any exit. The rock masses look like they may be unconnected to the wall surfaces around them.

**4. Likely target:** Dreadful Cave, map id 116313, the west exit. I am fairly confident about the room, since it is the only captured room. I am less sure the beige far panel is the exact piece meant. That is a guess based on its position along the west-northwest view.

_Read at intake on 2026-12-05 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1361.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.1239 covers it; this place is in its note of 2026-12-21.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 116313 W: cavekit wall pieces span the side (along -6..6); heights of this underground room not measurable against land Owed: a picture after the next bake (FIX.1239; dreadful-door:116313:side:west).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

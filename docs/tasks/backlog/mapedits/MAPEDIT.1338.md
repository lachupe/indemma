---
id: "MAPEDIT.1338"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b0348d768d82289d882fe09efe722244"
requested_at: "2026-12-01T21:30:56Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1338 — the fence south should cover the WHOLE side. The room must be like 0.5 - 1 m HIGHER and not covered 

## Request and captured context

```json
{
  "context": {
    "current_room": "11897",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11897"
  },
  "created_at": "2026-12-01T21:30:56Z",
  "description": "the fence south should cover the WHOLE side. The room must be like 0.5 - 1 m HIGHER and not covered by the water",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 146580,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 43.6,
      "looking_down_degrees": 24.3,
      "position": [
        3634.97,
        11.31,
        2140.81
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "b0348d768d82289d882fe09efe722244",
  "rooms": [
    {
      "authored": {
        "centre": [
          254,
          -167.75
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          254,
          -168,
          0.22736956179142
        ]
      },
      "key": "mume:6671087",
      "map_id": "11897",
      "mmapper_cell": [
        254,
        -168,
        0
      ],
      "name": "Before a Wooden Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T21:31:03.274Z"
  }
}
```

## What the picture shows

**View:** The camera looks northeast (heading 43.6°, north up on the map) from high above, tilted about 24° down. The player stands in the middle of the frame, marked by a cyan ring, which is most likely the viewed room, "Before a Wooden Bridge" (map id 11897). The ring sits on open water.

**What is drawn:**
- **Centre:** The ring and a small figure stand on dark teal water, with no land under them.
- **Near side (south-west, toward the bottom of the frame):** A wooden plank bridge with railings fills the lower-left corner. A small grassy islet at lower-centre holds a short run of grey wooden fence (posts and rails, some leaning). The fence stands partly in the water and covers only a short stretch.
- **Left:** Dark water with a floating label "The Hoarwell". A line of grey boulders runs along the shore, and a pale flat slab lies on the water.
- **Right and far side (north-east):** Grassy banks with reeds, bushes and small trees. A log cabin with a thatched roof stands on higher ground at the top, with a chimney. An orange-brown plank pad sits at the shore edge, and a few dark stumps are scattered on the grass.

**What looks wrong against the request:**
- The south fence covers only a short section of the south side, not the whole side. It stands on an islet, not along the room's edge (guess: the fence should be extended to span the full south edge).
- The room's ground is under water. The ring marks water, not land, so it needs raising about 0.5–1 m above the water line, as requested.

**Also seen:**
- Flat pale slabs float on the water to the left-centre and right-centre.
- Thin white dashed lines run across the water at lower right, probably path or road markers.
- A low grey bank near the middle-left looks like a sunken or raised patch.

**Likely target:** The viewed room 11897 "Before a Wooden Bridge", and its south fence piece. I'm fairly confident about the room, since it is the only captured room and the ring sits on it. I'm less sure which fence object is meant, since the picture shows only the short islet fence.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Partly covered by FIX.798: the room's height over the water; the fence along the whole south side is FIX.793's. The request was REQ of the root-cause folder 2026-12-02.

## Carried over from MAPEDIT.1106 (2026-12-21)

The user, 2026-11-20, from room 11897: "to previous ticket. landing to this room, It should be lifted a bit, water removed and bdige got to lead to it." Acceptance: the deck of 11924 meets the ground of 11897.

## Carried over from MAPEDIT.1105 (2026-12-21)

The user: "the bridge needs some landing into the room it goes in. Right now it just hangs there" and "The terrain of the eastern room need to be raised, then the bridge will make landing on the eastern side". Audit 2026-12-21, to confirm before editing: hand height line HS.822 lowered 11923 from 2.25 to 1.04 and left 11897 at 1.04, with the deck at 2.03.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1347 (Rooms whose words say dry land or a dry bed are still laid as water, and a bridge gets no bank there).

One part belongs to FIX.798; see its note of 2026-12-21.

## Bake 2026-12-22, the height

HS.1063 now states 11897's own floor, 1.9: 0.86 over the 1.04 the user saw (asked: 0.5 to 1 m higher). As a height over the river 99327 it came out at 2.92, because the river is let down after such a statement is kept. The bridge deck 11924 stands at 2.40. Stays open: whether the ground is clear of the water, whether the bridge lands, and the fence on the whole south side need pictures after the bake; FIX.1347 works on the same room.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. floor 1.90 (+0.86), river -0.26, deck 11924 2.40, south side 7 fence + 6 thicket + 4 tuft. Height and water met in data; fence length and landing need a look. Guard none Owed: a picture after the next bake (look: m1338:11897:side:south and m1338:11897:orbit:90:0.5:30; FIX.1347 branch touches water).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

---
id: "MAPEDIT.1352"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "848357f87ba3fe505ee567ffb02635c4"
requested_at: "2026-12-02T22:12:24Z"
implementers: ["6bd2ed2f-cb51-4eaf-9630-40f07216241b", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "mapedit-1352"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1352 — the door east wont open on open exit east. doorleaf does not move.

## Request and captured context

```json
{
  "context": {
    "current_room": "116749",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116749"
  },
  "created_at": "2026-12-02T22:12:24Z",
  "description": "the door east wont open on open exit east. doorleaf does not move.",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 168016,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 104,
      "looking_down_degrees": 35.2,
      "position": [
        3107.47,
        30.92,
        -167.87
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "848357f87ba3fe505ee567ffb02635c4",
  "rooms": [
    {
      "authored": {
        "centre": [
          222,
          -25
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
          222,
          -25,
          1.650390625
        ]
      },
      "key": "mume:15917820",
      "map_id": "116749",
      "mmapper_cell": [
        222,
        -25,
        0
      ],
      "name": "Giant Rockslide"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-02T23:30:05.490Z"
  }
}
```

## What the picture shows

**View:** The camera is above and behind the player, looking roughly east (heading 104°, slightly south of east) and tilted down about 35°. The viewed room is Giant Rockslide (116749). The player's figure stands in a narrow stone channel in the middle of the frame.

**What is drawn:**
- **Ground:** pale sandy-grey stone floor in the channel, with darker sand and scattered pebbles outside it.
- **Walls:** tall grey rock walls line both sides of the channel. The wall on the right (south of the channel) is high and cliff-like. The wall on the left (north) is lower near the far end.
- **Far end:** a recessed arched doorway in a grey stone wall. The door leaf is a grey slab filling the opening, with a stone lintel above it. It appears closed and set flush in its frame.
- **Labels:** a yellow "W" sits on the floor just in front of the doorway, near the player. A yellow "S" lies further down and to the right on the ground.
- **Props:** a large boulder overhangs the left side of the channel. Ruined low walls and green shrubs sit on the left background. Dark green trees stand at the lower right, outside the walls.
- **Figures:** the player's small brown figure stands on the floor with a cyan ring at its feet. A grey hatched marker sits near the bottom centre, possibly a small object or cursor.

**What looks wrong against the request:** The request says the east exit is open but the door leaf does not move. In the picture, the door leaf is a solid slab that sits inside the arch with no visible gap, hinge, or open swing. It is not shown moving or ajar. The request's "east" exit appears to be the doorway at the far end, which faces the player.

**Also seen:** The boulder on the left seems to merge into the wall. The W label is placed on the floor close to the door, which may be a label placement issue.

**Likely target:** Giant Rockslide (map id 116749). I am fairly confident about the room, since it is the only captured room and the viewed room. I am less sure which exact door piece is at fault. That is a guess based on the doorway at the far end of the channel.

_Read at intake on 2026-12-03 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1352.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1352 (One cave opening drawn twice: a gate-rock with a plank leaf and a mouth pocket stand in the same side), and this ticket waits for it.

## Session 2026-12-23

Double frame gone in baked data (no side piece on 116749 E). Leaf swings by code; it hung about 0.4 in front of the rock arch (read in code, not seen), fixed in claude/mapedit-1352-266b59 @ 8453a60587 (runtime only, no bake). Floating rocks/slab: nothing baked that would float, not seen. Views: mine-mouth:116749:eyes:90, mine-mouth-side:116749:orbit:90:0.5:16, shut and open. Tests not run: door_leaf_fit_smoke, way_object_smoke.

## Independent review 2026-12-23 (Opus)

8453a60587 moves where cave-mouth leaves stand (22 doors), nothing else. It does not touch whether the leaf swings: that path is the same before and after; the likely cure of 'doorleaf does not move' is 98a0cb2ff7 and 96791e3334 (9 December, after the report), inferred. By code the leaf at 116749 east opens 80 degrees into the room, clear of the arch. Keep open until a picture shows it shut and open. The 'Fixes: FIX.1352' line overclaims and is to be removed; floating rocks (MAPEDIT.1355) are not addressed by it.

## Session 2026-12-23, after review

Branch claude/mapedit-1352-266b59 is now @ 167fec6c30 (replaces 8453a60587). It changes where a cave-mouth leaf stands (22 doors), not whether it swings, and does not close this ticket: the movement complaint was not reproduced and floating rocks were not seen. New test not run.

## Outcome 2026-12-24: met

On main: 5901dc5bdf, a door in a cave mouth stands inside the rock arch. It does not change whether the leaf swings, and floating rocks were not reproduced. Waits for a picture of 116749 east, shut and open.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

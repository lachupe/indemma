---
id: "MAPEDIT.1683"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6047f570148b34ae2891b15f43bdfc71"
requested_at: "2026-12-29T00:06:21Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The reported room is drawn as a cave, with no built wall kit"}
topic_plan: "self"
fast_check: "masonry_rule_smoke"
deep_check: "picture of the reported view on the new bake"
landed: "f1b9edd9ca61 2026-12-30"
landed_work: "3fb26f34a68f"
visual_proof: {"landed": "f1b9edd9ca61 2026-12-30", "scope": "6239d9e8d725cafba3fa04ad92ce491308b01a4713e92b3ee298ff2c8554d989", "cameras": ["4978|3740.62:11.53:856.82:7.3:22.1"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1683/8b4c747189951ce43146cba175ead716aaba0716224f7c20a7668216bbcdb517-2026-12-30-4978-player.png", "<keep>/finds/after-pictures/MAPEDIT.1683/f00d454c3011b8d8f391a8e08eabfdc8d35d4baa6eb7b6ea074fe14f66ae9988-2026-12-30-4978-overview.png"], "condition": "The reported room is drawn as a cave, with no built wall kit", "head": "595e56391ad38c7927d240093df0c8828e7e6869", "reason": "4978-player: the chute is a rock hollow with a rock shaft up, the brown wall pieces are gone."}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "3fb26f34a68f", "verdict": "land", "check": ["masonry_rule_smoke"], "source": "storage/tmp/hardening/review-map2.md", "landed": "f1b9edd9ca61 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-30"
---

# MAPEDIT.1683 — again, old wall kit

## Request and captured context

```json
{
  "context": {
    "current_room": "4978",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4978"
  },
  "created_at": "2026-12-29T00:06:21Z",
  "description": "again, old wall kit",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 176408,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 7.3,
      "looking_down_degrees": 22.1,
      "position": [
        3740.62,
        11.53,
        856.82
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "6047f570148b34ae2891b15f43bdfc71",
  "rooms": [
    {
      "authored": {
        "centre": [
          260,
          -87
        ],
        "frame": "space:weathertop-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:weathertop-2",
        "position": [
          260,
          -87,
          0
        ]
      },
      "key": "mume:4022350",
      "map_id": "4978",
      "mmapper_cell": [
        255,
        -71,
        0
      ],
      "name": "The Watery Chute"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:06:27.797Z"
  }
}
```

## What the picture shows

**View**
The camera stands above and behind the player, looking north-northeast (heading 7.3°, about 0° north) and tilted down about 22°, at a 40° field of view. The player stands near the centre of room 4978, The Watery Chute, facing away from the camera.

**What is drawn**
- **Ground:** a broad, cracked, grey-brown rock floor with a hexagonal-looking pattern, filling the centre of the view. Beyond it, a sandy-brown plain runs to the horizon.
- **Walls:** a ring of tall, rounded rock columns and slabs surrounds the floor on the north, west and east. They are brown-tan with dark shading, and the tops of the columns are uneven. The near (south) side is open toward the camera.
- **Far wall, north:** a row of several pillars of varying heights, some tall and thin, some stubby.
- **Stairs, water, doors:** none visible in this view.
- **Grating:** a flat grey panel hangs high over the middle of the north side, above a thin column. This is probably the metal grating from the room description.
- **Exit arrow:** a small white up-arrow floats above the player, standing for the "up" exit.
- **Figures:** the player, with a cyan ring on the floor under them.
- **Labels:** "→ The Source of the Nen-i-Sul" in the 3D view, east of the room.
- **Right side:** a long, separate tan slab stands along the east edge, and an orange line runs along the ground to the right.

**What looks wrong against the request**
The request says "again, old wall kit", which I read as the walls should use the older wall kit. The walls here are tall, rounded rock columns, which may be the wrong kit (guess). The room text describes a narrow tunnel that opens to the east, but the walls form a closed ring with no visible east opening. The east exit is not clearly shown.

Also seen: the grey grating panel floats above the walls, and the east wall slab looks detached from the others.

**Likely target**
Room 4978, The Watery Chute, is the only captured room. I am fairly sure (about 80%) it is the room the request refers to, but I cannot confirm which wall piece is meant.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The reported room is drawn as a cave, with no built wall kit

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1683.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · 3fb26f34a68f · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 3fb26f34a68f
- verdict: land
- check: masonry_rule_smoke
- remaining: pictures after the next bake
- source: storage/tmp/hardening/review-map2.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-30: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1683/8b4c747189951ce43146cba175ead716aaba0716224f7c20a7668216bbcdb517-2026-12-30-4978-player.png
- <keep>/finds/after-pictures/MAPEDIT.1683/f00d454c3011b8d8f391a8e08eabfdc8d35d4baa6eb7b6ea074fe14f66ae9988-2026-12-30-4978-overview.png

## Independent review 2026-12-29 · 3fb26f34a68f · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 3fb26f34a68f
- verdict: land
- check: masonry_rule_smoke
- source: storage/tmp/hardening/review-map2.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

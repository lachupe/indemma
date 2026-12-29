---
id: "MAPEDIT.1680"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"
request_id: "5c7755edee1c193035a895246d17c674"
requested_at: "2026-12-29T00:04:02Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The reported room is drawn as a cave, with no built wall kit"}
topic_plan: "self"
fast_check: "masonry_rule_smoke"
deep_check: "picture of the reported view on the new bake"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "3fb26f34a68f", "verdict": "land", "check": ["masonry_rule_smoke"], "remaining": "pictures after the next bake", "source": "storage/tmp/hardening/review-map2.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
stage: "handed-over"
branch: "fix/reports-map-1229@3fb26f34a68f48d5fec0733039758a5251b46dd3"
worktree: "mume3d-h1639"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "machine": "archalpha", "worktree": "mume3d-h1639", "branch": "fix/reports-map-1229@3fb26f34a68f48d5fec0733039758a5251b46dd3", "started": "2026-12-29T19:30:04Z"}
---

# MAPEDIT.1680 — room name states fissure - this is a cave too

## Request and captured context

```json
{
  "context": {
    "current_room": "5116",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5116"
  },
  "created_at": "2026-12-29T00:04:02Z",
  "description": "room name states fissure - this is a cave too",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 145934,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.8,
      "looking_down_degrees": 37.8,
      "position": [
        3682.43,
        33.98,
        954.88
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "5c7755edee1c193035a895246d17c674",
  "rooms": [
    {
      "authored": {
        "centre": [
          256,
          -92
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
          256,
          -92,
          0
        ]
      },
      "key": "mume:715945",
      "map_id": "5116",
      "mmapper_cell": [
        256,
        -93,
        0
      ],
      "name": "End of Orchabal's Fissure"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:04:08.819Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading about 0.8°, so north is up on the map). It stands high and looks down at about 38°, with a 40° field of view. The player is in the middle of the floor of room 5116, End of Orchabal's Fissure. The room is the viewed and current room.

**What is drawn (relative to the viewed room):**
- **Floor:** Dark brown-grey cobblestone paving fills the whole room.
- **North (far, top of picture):** A pale stone wall with a recessed, darker panel. A pale stalagmite-like pillar with yellowish tones stands just beyond it, near the centre-north.
- **West (left):** A tall, light cream masonry wall running the full depth of the room.
- **South (near, bottom):** The walls are not clearly visible, and the floor ends at a dark edge.
- **East (right):** A mid-height masonry wall with a dark square doorway or opening towards the middle. A small dark hatch or window sits further right. Beyond it is grey natural rock terrain with a wooden timber frame.
- **Props:** Dark brown rubble and boulders scattered over the floor, mostly in the south and south-east.
- **Figure:** A small dark player figure with a green-cyan ground ring in the centre of the floor.
- **Labels:** No 3D labels. The room name and text appear only in the UI panel.

**What looks wrong against the request:** The request says the room name states "fissure" and that "this is a cave too". The walls of room 5116 are drawn as built, dressed masonry with a flat cobbled floor. They should be natural cave rock, in keeping with the description of limestone, stalactites and a crack in the rock. This is the main mismatch. Also seen: the outer rock ground to the east is cut off sharply by the room's east wall, and the north wall shows an odd dark floating shape near the top.

**Likely target:** Room 5116, End of Orchabal's Fissure (map id 5116, key mume:715945). I am fairly confident (about 80%) this is the room meant, since it is the only captured room and the one viewed. Whether the request wants the room's terrain changed to cave or only its wall textures is a guess.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The reported room is drawn as a cave, with no built wall kit

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1680.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · 3fb26f34a68f · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 3fb26f34a68f
- verdict: land
- check: masonry_rule_smoke
- remaining: pictures after the next bake
- source: storage/tmp/hardening/review-map2.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

---
id: "MAPEDIT.1678"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7fbdba79f0103e08da9a2fa13560f52d"
requested_at: "2026-12-29T00:01:36Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The reported room is drawn as a cave, with no built wall kit"}
topic_plan: "self"
fast_check: "masonry_rule_smoke"
deep_check: "picture of the reported view on the new bake"
landed: "3fb26f34a68f 2026-12-30"
landed_work: "3fb26f34a68f"
visual_proof: {"landed": "3fb26f34a68f 2026-12-30", "scope": "5ee3866bdd5d78bf663c0766c682fa45487df7a4cdd62a6824e39f3e2ccdbe4b", "cameras": ["5101|3829.95:28.52:967.68:15.7:36.7"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1678/37fbb04c01a6bfba75f564c5d083fa3b8cedfab86c3b99590b0b595365f84e77-2026-12-30-5101-player.png", "<keep>/finds/after-pictures/MAPEDIT.1678/07c5948431619ca6b754f4d173fc410d3921cc39939a7157fe450f0372b1e42f-2026-12-30-5101-overview.png"], "condition": "The reported room is drawn as a cave, with no built wall kit", "head": "595e56391ad38c7927d240093df0c8828e7e6869", "reason": "5101-player: the Troll-Home is a round rock hollow with rock walls. The built wall in front belongs to 5103 above it, whose text names stone cladding."}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "3fb26f34a68f", "verdict": "land", "check": ["masonry_rule_smoke"], "source": "storage/tmp/hardening/review-map2.md", "landed": "3fb26f34a68f 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-30"
---

# MAPEDIT.1678 — is this a troll home? This should be a cave

## Request and captured context

```json
{
  "context": {
    "current_room": "5101",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5101"
  },
  "created_at": "2026-12-29T00:01:36Z",
  "description": "is this a troll home? This should be a cave",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 122990,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 15.7,
      "looking_down_degrees": 36.7,
      "position": [
        3829.95,
        28.52,
        967.68
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "7fbdba79f0103e08da9a2fa13560f52d",
  "rooms": [
    {
      "authored": {
        "centre": [
          266,
          -94
        ],
        "frame": "space:a-great-dirty-cave",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:weathertop-2",
        "position": [
          266,
          -93,
          -1
        ]
      },
      "key": "mume:8917439",
      "map_id": "5101",
      "mmapper_cell": [
        265,
        -94,
        0
      ],
      "name": "The Troll-Home"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:01:42.192Z"
  }
}
```

## What the picture shows

**1. View:** The camera is high above the room, looking roughly north (heading about 16° toward east) and tilted down about 37°. The player stands in the viewed room, The Troll-Home (5101), near the centre of the pit.

**2. What is drawn:**
- **Ground:** A dark brown, packed-earth floor with a cobble or crack texture, lit warmly, filling a square pit.
- **Walls:** Pale tan masonry walls enclose the pit on the north, east and west sides, roughly knee-to-head height. The south (near) side is lower and darker, with grey stone blocks. Further outside, more grey wall slabs sit on the surrounding ground.
- **Stairs:** A stone staircase rises against the far north-east (right-far) wall, with a yellow "E" label and a small up arrow drawn on or beside it.
- **Props:** A rounded pile of brown rubble or trash sits against the west (left) wall.
- **Figure:** A small dark player figure stands in the centre with a cyan selection ring under its feet.
- **Sky/background:** Dark, unlit terrain and a blank backdrop beyond the walls.

**3. What looks wrong against the request:**
- The request says this should be a cave. The room is drawn as a built, walled rectangular pit with masonry and a stone staircase, not as hollowed-out cave rock. The walls and floor should be rough cave rock or earth, and the stairs probably should not be there.
- The room text says the only exit is "up" through the hole, but the picture shows an "E" label and an up arrow. The "E" marks an east exit that the room does not list.
- The request mentions a hole above; no opening or hole in a ceiling is drawn.

**Also seen:** Grey wall slabs stand outside the pit and look detached. The south wall seems lower than the others, and the outer walls overlap the pit edges.

**4. Likely target:** The Troll-Home, map id 5101 (key mume:8917439), the current and viewed room. I am highly confident. The wall and stair issues are the pieces the request most likely points at, with moderate confidence.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The reported room is drawn as a cave, with no built wall kit

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1678.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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
- <keep>/finds/after-pictures/MAPEDIT.1678/37fbb04c01a6bfba75f564c5d083fa3b8cedfab86c3b99590b0b595365f84e77-2026-12-30-5101-player.png
- <keep>/finds/after-pictures/MAPEDIT.1678/07c5948431619ca6b754f4d173fc410d3921cc39939a7157fe450f0372b1e42f-2026-12-30-5101-overview.png

## Independent review 2026-12-29 · 3fb26f34a68f · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 3fb26f34a68f
- verdict: land
- check: masonry_rule_smoke
- source: storage/tmp/hardening/review-map2.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

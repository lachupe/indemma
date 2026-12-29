---
id: "MAPEDIT.1605"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "f5c7008b6533fe5a03f21c8337cb7b6c"
requested_at: "2026-12-29T00:06:07Z"
reporter: "86c4c606"
verification: {"visual": "The hidden door 5132 east, once found, is a wooden board, not a stone slab; unfound it stays hidden."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over for the next bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de", "started": "2026-12-29T14:21:20Z"}
---

# MAPEDIT.1605 — exit east is a board, not stone

## Request and captured context

```json
{
  "context": {
    "current_room": "5132",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5132"
  },
  "created_at": "2026-12-29T00:06:07Z",
  "description": "exit east is a board, not stone",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 192058,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 59.9,
      "looking_down_degrees": 27.2,
      "position": [
        3708.8,
        18.49,
        844.85
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "f5c7008b6533fe5a03f21c8337cb7b6c",
  "rooms": [
    {
      "authored": {
        "centre": [
          259,
          -87
        ],
        "frame": "space:weathertop-2",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:weathertop-2",
        "position": [
          259,
          -87,
          1
        ]
      },
      "key": "mume:15369509",
      "map_id": "5132",
      "mmapper_cell": [
        259,
        -87,
        0
      ],
      "name": "Research Chamber"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:06:14.901Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks north-east (heading about 60°, between north and east, nearer east), tilted down about 27° and set high above the room. The viewed room is Research Chamber (map id 5132), and the player stands in it near the centre of the frame, marked by a teal ring.

**2. What is drawn:**
- **Ground:** Cobbled or flagstone floor in brown-grey, covering the whole room.
- **Walls:** Pale cream block walls, about two-thirds of a room height. The walls run along the near left and near right sides and the far side. The far-right wall segment is where the "board" label sits.
- **Props:**
  - Wooden bookshelves against the right wall and the far-right corner.
  - A dark wooden easel or notice board standing on the floor, left of centre.
  - A wooden cabinet and a crate near the far wall.
  - A wooden chair-like object and dark stains near the centre.
- **Figures:** The player character, centred, with a teal selection ring. A dark hooded figure stands near the right-hand shelves.
- **Labels:** A floating "board" label with a diamond marker, above the far-right wall segment.
- **Outside:** Rocky, tan hillside terrain beyond the left walls. A grey ledge or slab sits at the far right, outside the room.

**3. What looks wrong against the request:**
- The request says the east exit should be a board, not stone. The room text lists "e: board" as the east exit, and the "board" label is drawn on the far-right wall segment. That segment, however, appears to be a plain stone wall block, not a board. It should be a wooden board in the east opening, instead of stone blocks.
- **Also seen:** A grey slab at the far right, outside the room, may be a stray piece of terrain. The wall tops look uneven in places.

**4. Likely target:** Research Chamber, map id 5132, east exit. I am fairly confident (about 75%) about the room. The exact wall segment is a guess, based on the "board" label and the room text.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The hidden door 5132 east, once found, is a wooden board, not a stone slab; unfound it stays hidden.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1605.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

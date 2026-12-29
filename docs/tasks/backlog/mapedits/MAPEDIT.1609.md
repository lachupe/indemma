---
id: "MAPEDIT.1609"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "c2de16147a440d4e328f06be0b099abe"
requested_at: "2026-12-29T00:08:39Z"
reporter: "86c4c606"
verification: {"visual": "The exit south of 5630 lines up with the stair of the next room."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over for the next bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de", "started": "2026-12-29T14:21:30Z"}
---

# MAPEDIT.1609 — E S, the exit, is not adjuoint to the stair. The stair sits a bit more to the right

## Request and captured context

```json
{
  "context": {
    "current_room": "5631",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5631"
  },
  "created_at": "2026-12-29T00:08:39Z",
  "description": "E S, the exit, is not adjuoint to the stair. The stair sits a bit more to the right",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 148096,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 17.2,
      "looking_down_degrees": 20.6,
      "position": [
        4672.47,
        28.91,
        603.92
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "c2de16147a440d4e328f06be0b099abe",
  "rooms": [
    {
      "authored": {
        "centre": [
          319,
          -69
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          319,
          -69,
          1
        ]
      },
      "key": "mume:9276546",
      "map_id": "5631",
      "mmapper_cell": [
        320,
        -64,
        0
      ],
      "name": "Crumbling Stairs"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:08:45.718Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands above and behind the room, looking northward (heading about 17° from north, so slightly toward the east) and angled down about 21°. The viewed and current room is Crumbling Stairs (map 5631), which has exits east and up.

**2. What is drawn:**
- **Ground:** Dark olive-brown earth and grass around the fortress, with a paler flagstone patch in the lower-middle area.
- **Walls:** Tan, block-built stone walls form the room's enclosure. A wall runs across the foreground, and a higher wall with a doorway-like opening sits on the left.
- **Openings:** A small arched opening is in the middle-right wall, and another arched opening is low on the right near the foreground.
- **Stairs:** A straight staircase rises along the right-hand wall, toward the east side of the room.
- **Props:** Dark rubble heaps lie on the floor, and a broken stone column or pillar stands near the centre.
- **Markers:** A small up-arrow sits near the centre of the floor, marking the up exit. A "flagstone" label with a down-pointing arrow is at lower right.
- **Other:** Dark shrubs and a low hedge line the far ground to the north.

**3. What looks wrong against the request:** The request says the east exit is not adjacent to the stair, and the stair should sit a bit more to the right. In the picture, the stair is on the right-hand wall, but the exit marker shown for the room is the up arrow in the centre, not an east marker placed beside the stair. The arrow for the up exit appears to be placed away from the stair, so the stair and the exit do not line up as the request describes.

**Also seen:** The up arrow floats above the floor in the centre. The rubble piles and the column have no clear link to any exit.

**4. Likely target:** Crumbling Stairs, map id 5631, is the only captured room and is almost certainly the one meant. I am fairly confident about that, but less sure which exit marker the "E S" wording refers to, since the picture shows an up marker rather than an east one.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The exit south of 5630 lines up with the stair of the next room.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1609.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

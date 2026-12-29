---
id: "MAPEDIT.1613"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "658f276b72a49c978c73e4883aaa3b02"
requested_at: "2026-12-28T23:55:14Z"
reporter: "86c4c606"
verification: {"visual": "117078 shows one signboard, hanging from the street-lamp."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over for the next bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de", "started": "2026-12-29T14:21:36Z"}
---

# MAPEDIT.1613 — Two signs!

## Request and captured context

```json
{
  "context": {
    "current_room": "117078",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117078"
  },
  "created_at": "2026-12-28T23:55:14Z",
  "description": "Two signs!",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 185322,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 14.4,
      "looking_down_degrees": 0.2,
      "position": [
        3488,
        3.55,
        1200
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "658f276b72a49c978c73e4883aaa3b02",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -110
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          244,
          -110,
          0.434782594442368
        ]
      },
      "key": "mume:15496063",
      "map_id": "117078",
      "mmapper_cell": [
        244,
        -110,
        0
      ],
      "name": "Sign of the Prancing Pony Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-28T23:55:21.483Z"
  }
}
```

## What the picture shows

**View:** The camera stands outside the Sign of the Prancing Pony Inn (map id 117078, the current and viewed room) at about 3.5 units high, looking level toward the north on a heading of 14.4°, slightly east of north. The camera is at street level, facing the inn's front wall.

**What is drawn:**
- **Centre:** A doorway with a dark blue-grey frame and a wooden floor and interior visible beyond it. Light comes through a window at the far end.
- **Left of the door (west):** Half-timbered white plaster with dark brown beams, and a green-shuttered upper window at the top edge.
- **Right of the door (east):** Similar plaster on the upper wall, with a darker brick or stone wall further right.
- **Hanging signs:** Two signs hang from iron brackets on a tall pole. Each has a teal frame and a cream-white horse on a green ground. The left sign hangs lower and closer to the door; the right sign hangs from a separate arm further right.
- **Lantern:** A black lantern hangs from the left bracket and overlaps the left sign's painting. A "Cage" hover label is shown near the lantern.
- **Ground:** Sandy, beige dirt road in the foreground, with a flagstone pavement on the right.

**What looks wrong against the request ("Two signs!"):** The request is ambiguous. The picture already shows two signs, so the likely complaint is that the signs are not right: either a second sign should be added or the two should be clearly separated. The lantern sits over the left sign's painting, which may be the problem.

**Also seen:** The lantern overlaps the left sign. No gaps, floating or sunken pieces are clear in this view.

**Likely target:** The viewed room, 117078 (Sign of the Prancing Pony Inn). I am fairly sure of this, since it is the only captured room and the camera is viewing its front. Which sign or sign pieces the request means is a guess.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- 117078 shows one signboard, hanging from the street-lamp.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1613.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Picture check 2026-12-29

Picture check on mapedit/last-1229, 2026-12-29 (storage/rented/results/mapedit-last-1229-1229-115807-946422/f117078b.png): one signboard is left; it hangs on its own post beside the inn door, not on the street-lamp.

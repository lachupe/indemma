---
id: "MAPEDIT.1347"
kind: "mapedit"
status: "blocked"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "d813ecc6f39fbf0bf7e2cfcf14a6ce4f"
requested_at: "2026-12-01T22:40:30Z"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "feat/rivendell-homes-1444-1223"
worktree: "mume3d-homes-1444"
stage_note: "Assigned to House kit on the user's word (2026-12-24: 'assign them to yourself'); not started unless a branch is named"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-homes-1444", "branch": "feat/rivendell-homes-1444-1223", "started": "2026-12-24T21:47:56Z"}
---

# MAPEDIT.1347 — this seems to be a crude stone house actually

## Request and captured context

```json
{
  "context": {
    "current_room": "13419",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13419"
  },
  "created_at": "2026-12-01T22:40:30Z",
  "description": "this seems to be a crude stone house actually",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 53192,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        4928,
        21.39,
        1927.1
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "d813ecc6f39fbf0bf7e2cfcf14a6ce4f",
  "rooms": [
    {
      "authored": {
        "centre": [
          334,
          -154
        ],
        "frame": "space:hall-of-celebration",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:hall-of-celebration",
        "position": [
          334,
          -154,
          0
        ]
      },
      "key": "mume:1154186",
      "map_id": "13419",
      "mmapper_cell": [
        334,
        -154,
        0
      ],
      "name": "A Crude Stone Shelter"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-01T22:40:36.433Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 0), tilted about 46° down, at height 21.4 above a ground that is mostly rock. The player stands near the image centre, in the viewed room 13419 "A Crude Stone Shelter". The player figure has a cyan selection ring under it.

**What is drawn:**
- **Centre, near the player:** a open floor of pale brown-grey stone, with lighter orange-brown patches toward the bottom (south) of the view.
- **Far (north) and left (west):** a large, high, rounded rock mass with a dark curved trench or ledge running across its top. The left side slopes down steeply.
- **Right (east):** a tall dark rock wall along the top right, and a broad lower rock surface running to the right edge.
- **Bottom centre (south, nearest):** a flat olive-green slab that looks like a separate ground tile.
- **Right edge, mid-distance:** a small pale down-arrow above a dark square opening.
- **Ground markings:** a faint dashed white line on the lower centre of the floor, and a pale slab at the top-left edge.

**What looks wrong against the request:** The request says the room is a crude stone house. The picture shows no house: there are no built walls, no door, no roof, and no doorway. The room is drawn as natural rock terrain with a rocky mass rising around the player. If the room should read as a built shelter, the walls and enclosure are missing or the surface is wrong.

**Also seen:**
- The olive-green flat slab at the bottom looks like a ground tile that does not match the rock.
- The dark square with a down arrow on the east side looks like a down exit.
- The pale slab at top-left and the dashed line on the floor look like stray or helper geometry.

**Which pieces the request points at:** Room 13419 "A Crude Stone Shelter" (map id 13419). I am confident, since it is the viewed and current room. Which specific walls or floor the user means is a guess; the rock mass around the player is the most likely target.

_Read at intake on 2026-12-02 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Partly covered by FIX.797: the place's kind (step 4) once filed; this ticket is "a crude stone house actually". The request was REQ of the root-cause folder 2026-12-02.

## Status 2026-12-23

Looked into today; it waits on a model: a crude dwarven stone shelter in a hillside. inside: rough stone walls, roofed; outside at 13420 is still the cave mouth of the instance

## Model question 2026-12-24

The user, asked about a new model here: "Align with house kit session". Not ordered; the question is with House kit (board, 2026-12-24).

## House kit 2026-12-24

House kit: a model, no kit part fits. About 15 Meshy credits; waits for the user's yes.

## Model approved 2026-12-24

The user approved the model: "Well, ok". The picture waits for the picture tool's limit (2026-12-26 23:34), then Meshy, about 15 credits.

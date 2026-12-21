---
id: "MAPEDIT.1365"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "f2527a89dc5d12ce82ef55756d1239ae"
requested_at: "2026-12-06T17:40:39Z"
stage: "in-progress"
branch: "mapedit/1221-ledge"
worktree: "mume3d-me1221d"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221d", "branch": "mapedit/1221-ledge", "started": "2026-12-21T20:22:19Z"}
---

# MAPEDIT.1365 — this shelf or ledge room should be lower, like at the middle below the bridge

## Request and captured context

```json
{
  "context": {
    "current_room": "8207",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8207"
  },
  "created_at": "2026-12-06T17:40:39Z",
  "description": "this shelf or ledge room should be lower, like at the middle below the bridge",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 225498,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 332.9,
      "looking_down_degrees": 17,
      "position": [
        6620.44,
        122.84,
        302.14
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "f2527a89dc5d12ce82ef55756d1239ae",
  "rooms": [
    {
      "authored": {
        "centre": [
          438.75,
          -52
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          439,
          -52,
          24.1983699798584
        ]
      },
      "key": "mume:12433394",
      "map_id": "8207",
      "mmapper_cell": [
        439,
        -53,
        0
      ],
      "name": "Ledge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-06T17:40:45.733Z"
  }
}
```

## What the picture shows

**View:** The camera stands low on the south side of a gorge and looks north-northwest (heading 333°, slightly west of north), tilted down about 17°. The viewed room is Ledge (map id 8207), which is the only captured room. I think the player is looking at this ledge, but that is a guess.

**What is drawn:**
- **Far (north):** A tall cliff of layered orange-brown rock fills the centre of the view, with grey cliffs on both sides.
- **Centre:** A raised grey stone ledge or plateau sits in the middle distance, with boulders on top. Two small floating arrow glyphs (↓ and ↑) mark it near its top.
- **Below the ledge (south, near):** A dark wooden plank or ramp runs diagonally down the front of the ledge, and a thin wooden ladder-like structure hangs down the cliff face toward the bottom centre.
- **Right (east):** A green-grey water channel curves past the ledge's right side and runs toward the foreground. A sandy, tan terrace sits higher on the far right, with grass tufts and a small pile of brown rocks.
- **Left (west):** Pale boulders and a sandy shelf, with a shallow water strip behind them at mid-left.
- **Foreground:** A grey stone face drops from the ledge down into the water. A brown slab stands at bottom right. No figures are visible.

**What looks wrong against the request:** The request asks for this ledge to be lower, like the middle section below the bridge. The ledge stands well above the water, with a tall grey drop beneath it. I think the "bridge" is the wooden plank or ladder structure, but that is a guess. The ledge's height relative to that structure looks like the thing to change.

**Also seen:** Floating yellow criss-cross lines in the upper left sky, which look like route or exit arrows. A grey, foggy gap at the top-left edge. Loose vertical grass and stick strips standing in front of the cliffs. Cliff textures show seams and overlapping slabs.

**Likely target:** Ledge, map id 8207. Confidence is moderate, about 70%, because only one room was captured and the camera's coordinates don't obviously match the room's display position.

_Read at intake on 2026-12-06 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1365.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

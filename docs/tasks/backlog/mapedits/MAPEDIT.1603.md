---
id: "MAPEDIT.1603"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
request_id: "ae4f0f5f2967aada797277f3b14519b4"
requested_at: "2026-12-29T00:02:44Z"
reporter: "86c4c606"
verification: {"visual": "In 5115 the timber support stands whole under the ceiling, no part inside the rock."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "handed-over"
branch: "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de"
worktree: "mume3d-last-mapedits-1229"
stage_note: "handed over for the next bake"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229@7a0509cf912cc562863f07b941f39402458318de", "started": "2026-12-29T14:21:15Z"}
---

# MAPEDIT.1603 — the upper part of this support hides in the rock

## Request and captured context

```json
{
  "context": {
    "current_room": "5115",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5115"
  },
  "created_at": "2026-12-29T00:02:44Z",
  "description": "the upper part of this support hides in the rock",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 153464,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 349.7,
      "looking_down_degrees": 42.4,
      "position": [
        3706.17,
        37.3,
        951.44
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "ae4f0f5f2967aada797277f3b14519b4",
  "rooms": [
    {
      "authored": {
        "centre": [
          257,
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
          257,
          -92,
          0
        ]
      },
      "key": "mume:7800348",
      "map_id": "5115",
      "mmapper_cell": [
        257,
        -93,
        0
      ],
      "name": "Orchabal's Fissure"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:02:50.435Z"
  }
}
```

## What the picture shows

**View:** The camera looks north (heading 349.7°, almost due north, slightly west) and tilts down about 42° from a height of about 37 units. The viewed room is Orchabal's Fissure (map id 5115), which is also the current room. It is the only captured room.

**What is drawn:**
- **Centre, ground level:** A timber support frame, two dark wooden posts joined by a horizontal cap beam at the top. The posts stand on pale tan-grey rock, and the tooltip "Timber Supports" is shown beside it. Small dark rubble lies at the base.
- **Around the support:** Uneven limestone ground in light grey-tan, shaded brown near the lower part of the view.
- **Left (west):** A pale stone building with a grey-white wall, a window and a dark wooden door low on its face. Its roof edge meets the rock.
- **Behind (north, far):** A large dark brown rock overhang or ceiling, with a pale grey rock face to the right.
- **Figure:** A pale, faint grey shape hangs above the building's roof line.
- **Marker:** A small yellow up-arrow floats above the building's roof, near the grey shape.

**What looks wrong against the request:** The request says the upper part of the support should hide in the rock. Instead, the whole timber frame, including the full cap beam at the top of the posts, stands clear of the surroundings. It is not sunk into the ceiling or rock face. The top of the support should be embedded in the rock so that only the posts show, and the cap beam should not be visible.

**Also seen:** The up-arrow above the building is floating and does not sit on any surface. The grey figure above the roof is also unattached to any object. The building's walls appear to overlap the cliff at the left edge.

**Likely target:** Room 5115, Orchabal's Fissure, the timber support piece in the centre of the view. I am highly confident in the room and fairly confident in the support as the object.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- In 5115 the timber support stands whole under the ceiling, no part inside the rock.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1603.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Picture check 2026-12-29

Picture check on mapedit/last-1229, 2026-12-29 (storage/rented/results/mapedit-last-1229-1229-115807-946422/f5115.png): the timber frame stands whole under the drawn rock.

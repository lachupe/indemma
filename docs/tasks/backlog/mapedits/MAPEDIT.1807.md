---
id: "MAPEDIT.1807"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "40bf3ec3ccabb9daf1478e7989bf2cbb"
requested_at: "2026-12-30T02:26:27Z"
reporter: "86c4c606"
verification: {"visual": "A picture shows it as the acceptance says"}
topic_plan: "self"
fast_check: "quick_strip_smoke or room_card_smoke"
deep_check: "landing gate"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and small map fixes", "mume-7c"]
landed: "6431d0538d21 2026-12-31"
review: {"reviewer": "fresh indemma-reviewer a41081914c9fd7c5b", "model": "opus", "day": "2026-12-30", "sha": "c9f425faf5a3", "verdict": "land", "check": ["room_card_smoke"], "source": "storage/topics/mapfix-1230/review-1806-1807.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "landed": "6431d0538d21 2026-12-31"}
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# MAPEDIT.1807 — Tooltip for "in an instance" should show, which instance, its name and may be a few stats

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
  "created_at": "2026-12-30T02:26:27Z",
  "description": "Tooltip for \"in an instance\" should show, which instance, its name and may be a few stats",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 187894,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3488,
        23.05,
        1219.76
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "40bf3ec3ccabb9daf1478e7989bf2cbb",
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
    "received_at": "2026-12-30T02:26:35.792Z"
  }
}
```

## What the picture shows

1. **View:** The camera looks north (heading 0), tilted about 46° down, at a height of roughly 23 units. It is inside the Sign of the Prancing Pony Inn (map id 117078), which is also the viewed and current room. The player "Agronom" stands near the centre of the room's floor.

2. **What is drawn:**
   - **Ground:** grey cobblestone or flagstone floor covering the whole view. A large round stone fountain with a blue water basin sits south-east of the player, toward the lower right of the view. Its label reads "large fountain".
   - **Walls:** the far (north) wall is tall and timber-framed, with dark diagonal lattice beams and pale plaster panels. Its upper part is lit by a warm yellow window at top centre and an orange-lit window at upper left, both set in dark shutters.
   - **Openings and stairs:** a stone staircase or doorway is centred in the north wall, running up toward the window. A dark doorway or opening is near the lower centre.
   - **Props:** a framed picture or sign hangs on the right side of the far wall. A dark post or block stands in the lower centre, and a dark pillar or table is at lower right.
   - **Figures:** the player (Agronom) stands centre, with a teal selection ring at its feet. An NPC labelled "Old man" stands right of centre, toward the fountain side. A small figure sits high on the left beam.
   - **Labels:** the room title "Sign of the Prancing Pony Inn #117078" and the status line "old man is walking around, cleaning up" are shown at top left.

3. **Against the request:** The request concerns a tooltip for "in an instance". The screenshot shows the typed bug report text ", which instance, its name and may be a few stats" in a dialog, and no tooltip is visible, so nothing in the 3D room contradicts it.
   - **Also seen:** a grey, smoky haze fills the middle of the floor. There is a dark, unclear block at lower left-centre that could be a stray slab or table, and the stair block at the north wall looks abruptly placed. These are guesses and may not be errors.

4. **Captured pieces:** The only captured room is Sign of the Prancing Pony Inn, map id 117078. I am confident the picture shows this room, since the title and viewed room match. The request itself is about the client's tooltip, not about any specific map piece, so I cannot point to a room or wall that needs changing.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The tooltip of the place mark ("In an instance") names the instance the room belongs to and gives a few stats: its rooms and storeys, and how many rooms the character has seen where that is recorded.
- With discovery on, the tooltip gives away no total the player has not found.
- Miniature and legend home marks name their place too when it has a name; a place without a name keeps today's words.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1807.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · c9f425faf5a3 · fresh indemma-reviewer a41081914c9fd7c5b

- reviewer: fresh indemma-reviewer a41081914c9fd7c5b
- model: opus
- day: 2026-12-30
- sha: c9f425faf5a3
- verdict: land
- check: room_card_smoke
- source: storage/topics/mapfix-1230/review-1806-1807.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.

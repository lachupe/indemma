---
id: "MAPEDIT.1699"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "eec970242c47348eb2fabb604972ce7e"
requested_at: "2026-12-29T00:41:36Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1595"
---

# MAPEDIT.1699 — well, this is one bridge, it is apparently in the 2 rooms between exits up and down and it is curved

## Request and captured context

```json
{
  "context": {
    "current_room": "105229",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105229"
  },
  "created_at": "2026-12-29T00:41:36Z",
  "description": "well, this is one bridge, it is apparently in the 2 rooms between exits up and down and it is curved. like S or smething",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 241766,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 350.1,
      "looking_down_degrees": 61.9,
      "position": [
        5877.12,
        54.09,
        -184.07
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "eec970242c47348eb2fabb604972ce7e",
  "rooms": [
    {
      "authored": {
        "centre": [
          397.25,
          -4.75
        ],
        "frame": "space:northern-entrance-of-the-last-homely-home",
        "size": [
          0.5,
          1.5
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          393,
          -22,
          1
        ]
      },
      "key": "mume:243347",
      "map_id": "105229",
      "mmapper_cell": [
        398,
        0,
        0
      ],
      "name": "The Curving Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:41:43.064Z"
  }
}
```

## What the picture shows

**View**

The camera is high and tilted about 62° down, looking roughly north (heading 350°) over the bridge. The viewed room is The Curving Bridge (map id 105229), which is also the current room. Its description and exits line ("Exits: west, down") are readable in the top-left overlay.

**What is drawn**

- **Ground:** A long brown wooden-plank deck runs diagonally from the upper left toward the right, bending where it changes direction. Beyond it on the far side are green lawns.
- **Walls:** Cream stone parapets with arched recesses edge the deck and the terraces. A tall grey-green block fills the upper middle.
- **Hedges/props:** Sculpted green hedges stand in a column along the deck's centreline near the middle, with more bushes in the lower centre. A round stone fountain sits on the left of the deck.
- **Stairs/marker:** Near the centre, a dark grey block carries two upward-pointing arrows. This is probably the steep stair marker, but its exact form is a guess.
- **Labels:** "Wall Relief" is a tooltip, and the "bug report" box is a UI overlay, not part of the 3D view.

**What looks wrong against the request**

- The request says the bridge lies between **up and down** exits. The captured room lists **west and down**, with no up exit. Any "up" link is not shown in this room's data.
- The request says the bridge is S-shaped. The deck shows bends, but the hedges sit mostly on one centreline rather than clearly on both sides, as the room description says.

**Also seen:** The arrow block near the centre looks like a stair or exit arrow standing on the ground. The map is otherwise continuous; no gaps or floating pieces are obvious.

**Likely target**

- **The Curving Bridge (105229):** high confidence that this is the bridge in question, since it is the only captured room and the description matches the scene.
- **The second room of the pair:** not captured, so I cannot name it or its id. The "up" exit is probably in that room, but this is a guess.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1699.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1595

The same report of the user, already built there and handed over for the bake of 29 December

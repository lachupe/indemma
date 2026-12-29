---
id: "MAPEDIT.1695"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5ab397e57cc9622fdebc22b4886cef32"
requested_at: "2026-12-29T00:26:23Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "MAPEDIT.1594"
---

# MAPEDIT.1695 — this "platform" also has to climb E N and then more E N as we did with the souther platforms

## Request and captured context

```json
{
  "context": {
    "current_room": "8028",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8028"
  },
  "created_at": "2026-12-29T00:26:23Z",
  "description": "this \"platform\" also has to climb E N and then more E N as we did with the souther platforms",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 184492,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 355,
      "looking_down_degrees": 30.1,
      "position": [
        5993.19,
        37.57,
        -20.48
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "5ab397e57cc9622fdebc22b4886cef32",
  "rooms": [
    {
      "authored": {
        "centre": [
          400,
          -29.5
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          2
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          400,
          -30,
          -1
        ]
      },
      "key": "mume:16277215",
      "map_id": "8028",
      "mmapper_cell": [
        406,
        -27,
        0
      ],
      "name": "A Rocky Ledge by the River"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:26:29.886Z"
  }
}
```

## What the picture shows

**View:** The camera is above and behind the room, looking north (heading 355°) and tilted about 30° down, with a 40° field of view. The viewed room is 8028, "A Rocky Ledge by the River" (exits: east, down). The player's current room is the same.

**What is drawn:**
- **Ground:** Mostly green grass, with brown dirt patches. A dark brown, almost black recess sits near the centre-bottom, with a small arrow pointing down into it, so it probably marks the down exit.
- **Path and rocks:** A winding path of grey boulders runs from the bottom centre up the left side of the view, toward the north-west.
- **Fences:** Wooden fences run across the middle right, roughly east and west of the view, with bushes alongside.
- **Water:** A blue river lies to the right (east), with a waterfall and a tan cliff beyond it on the far right.
- **Buildings:** A white timber house with a dark green roof sits centre-left. A larger green-roofed building stands centre-right. Another building is at the top centre, and a green-roofed structure with a white wall is at the far left.
- **Other:** Tall trees fill the north side. A small wooden gatehouse is at the top left.
- **UI:** A "bug report" text box reads "en more E N as we did with the souther platforms". The minimap shows Rivendell.

**What looks wrong against the request:**
- The request asks the platform to climb east and north, then further east and north, as the southern platforms do. The picture shows no visible northward climb or stair rising from this room. The only exits listed are east and down, and the marked feature is a down recess, not an ascent.

**Also seen:**
- Small arrows float near the centre-bottom and the middle right, possibly standing for exits.
- The dark patch on the ground may be a shadow or scorch mark rather than an opening.

**Likely target:** Room 8028 (certain it is the viewed room). The request most likely concerns the path or platform stepping out of it, but which piece it means is a guess.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1695.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by MAPEDIT.1594

The same report of the user, already built there and handed over for the bake of 29 December

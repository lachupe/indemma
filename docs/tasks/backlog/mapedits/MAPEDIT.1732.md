---
id: "MAPEDIT.1732"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5697625e299322936499acf0a492dba7"
requested_at: "2026-12-29T01:10:31Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
closed: "2026-12-29"
superseded_by: "FIX.2252"
---

# MAPEDIT.1732 — rusted gate is exit UP, not down

## Request and captured context

```json
{
  "context": {
    "current_room": "3852",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3852"
  },
  "created_at": "2026-12-29T01:10:31Z",
  "description": "rusted gate is exit UP, not down",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 243216,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 327.9,
      "looking_down_degrees": 18.3,
      "position": [
        3025.79,
        4.16,
        -377.56
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "5697625e299322936499acf0a492dba7",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
          -11
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          215,
          -11,
          0
        ]
      },
      "key": "mume:640209",
      "map_id": "3852",
      "mmapper_cell": [
        215,
        -11,
        0
      ],
      "name": "Small Pond under the Cliff"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:10:37.935Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands at about player height (y 4.2), tilted down about 18°, looking along heading 328°, which is north-northwest with north up on the map. The player figure stands on the floor of room 3852, Small Pond under the Cliff, and the viewed room is the same room.

**2. What is drawn:**
- **Ground:** Grey-beige flagstones cover the floor. A wooden grate or hatch lies flat in the floor near the centre-left, with a light stone rim and a stone kerb at its near edge. A small grey boulder sits to its left.
- **Grate label:** A floating label reads "rustedgrate" above the grate, and an up arrow is drawn on the grate's surface.
- **Walls:** A tall pale stone-block cliff face fills the centre and right of the view. A wooden ladder leans against the wall on the far left.
- **Water:** A pale waterfall or stream runs down the left side of the view, and dark water lies at the left edge of the floor.
- **Right side:** A large wooden-framed gate or door stands at the right, with a heavy wooden frame.
- **Figure:** The player figure stands beside the grate, with a cyan selection ring at its feet.
- **Bug report box:** It contains the text "rusted gate is exit UP, not down".

**3. What looks wrong:** The request says the rusted gate should be an UP exit, not DOWN. The picture shows the grate with an up arrow, and the room text lists "[up]" among the exits, so the 3D view already shows up. The mismatch is probably in the saved map data, which may still store this exit as down. This is a guess, since the picture cannot show the stored data. Also seen: the cliff wall has no visible door or opening beyond the grate.

**4. Likely target:** Room 3852, Small Pond under the Cliff (mmapper cell 215, -11, 0), and its "rustedgrate" exit, which is the flat grate in the floor. I am fairly confident (about 85%) that the request refers to this room and grate. I am less sure (about 60%) that the stored exit direction is the only problem.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1732.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-29 by FIX.2252

The same report of the user, already built there and handed over for the bake of 29 December

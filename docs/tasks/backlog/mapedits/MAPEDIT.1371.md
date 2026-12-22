---
id: "MAPEDIT.1371"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ea6cd2a9f57f8979baa390e7435c8216"
requested_at: "2026-12-08T20:36:44Z"
closed: "2026-12-08"
---

# MAPEDIT.1371 — the city wall and i think walls kits are too bright white and flaky

Superseded by [FIX.1005](../fixes/FIX.1005.md): the same regression (kit and wall materials white).

## Request and captured context

```json
{
  "context": {
    "current_room": "11602",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11602"
  },
  "created_at": "2026-12-08T20:36:44Z",
  "description": "the city wall and i think walls kits are too bright white and flaky",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 141980,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 324.9,
      "looking_down_degrees": 19.1,
      "position": [
        2999.86,
        15.09,
        2639.01
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "ea6cd2a9f57f8979baa390e7435c8216",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
          -198
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          212,
          -198,
          0
        ]
      },
      "key": "mume:3763182",
      "map_id": "11602",
      "mmapper_cell": [
        248,
        -173,
        0
      ],
      "name": "Outside the South Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T20:36:50.565Z"
  }
}
```

## What the picture shows

**View:** The camera stands northwest of the scene (heading 324.9°), looking down about 19° from a low height. The viewed and current room is 11602, "Outside the South Gate of Tharbad". The player's figure stands on the paved ground near the centre of the picture, marked by a cyan ring.

**What is drawn:**
- **Ground:** Olive-green grass covers most of the picture. A grey-brown cobbled paved area sits in the middle and right, with a low dark stone kerb along its edges.
- **Foreground left:** A dark grey stone building with a doorway, partly semi-transparent and ghosted.
- **Centre and right:** Long white carved wall segments with a repeated pointed-notch pattern, stepping up and running diagonally into the distance. Beige flat panels sit behind them on the right.
- **Background:** A round grey stone tower with a conical roof on the left. Tan and white houses with brown roofs stand at the back right. A dark grey wall line runs along the horizon on the far left.
- **Props:** Small dark pillars or posts stand among the houses. Orange-brown triangular markers form a line on the grass at the far left.
- **Labels:** Faded place names ("The Grey Havens", "The Old Forest", "Hobbiton", "The Prancing Pony") appear along the top edge.

**What looks wrong against the request:**
- The white wall kit at the centre and right is too bright and white, and its carved notches look chipped and flaky. It should be a darker, weathered stone that matches the grey stone of the tower and gatehouse.

**Also seen:**
- The gatehouse walls at the left are semi-transparent and ghosted.
- The orange-brown triangular markers on the left grass look like stray arrows or markers.
- Some white wall segments overlap and meet at awkward angles.

**Likely target:** The white wall kit pieces in the centre and right, near room 11602. I am fairly confident about the wall, since the request names it and the picture shows it prominently. I am less sure whether the request means only the white wall pieces or the whole wall assembly.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1371.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

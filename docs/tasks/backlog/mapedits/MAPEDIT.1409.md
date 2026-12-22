---
id: "MAPEDIT.1409"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5d13d43e5e7eedd89ae0728e8566c0d3"
requested_at: "2026-12-08T21:58:09Z"
landed: "62ba87491e16 2026-12-09"
asked_user: "2026-12-16 62ba87491e16 8c7bcbb3e6462d72 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
superseded_by: "MAPEDIT.1460"
closed: "2026-12-18"
---

# MAPEDIT.1409 — this concrete squarew block as exit down is strange here. ladder would be better

## Request and captured context

```json
{
  "context": {
    "current_room": "110713",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110713"
  },
  "created_at": "2026-12-08T21:58:09Z",
  "description": "this concrete squarew block as exit down is strange here. ladder would be better",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 86918,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 232.5,
      "looking_down_degrees": 8,
      "position": [
        421.75,
        8.39,
        815
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "5d13d43e5e7eedd89ae0728e8566c0d3",
  "rooms": [
    {
      "authored": {
        "centre": [
          51,
          -87
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          51,
          -87,
          0.797173917293549
        ]
      },
      "key": "mume:12784833",
      "map_id": "110713",
      "mmapper_cell": [
        49,
        -94,
        0
      ],
      "name": "Narrow Pier"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T21:58:20.315Z"
  }
}
```

## What the picture shows

**View**

The camera stands above and off the seaward end of the pier, looking southwest (heading 232.5°) and tilted down 8°, about 8 units above the deck. The viewed room is Narrow Pier (map id 110713), and the player stands on its deck, marked by a cyan ring at their feet.

**What is drawn**

- **Deck:** a long brown wooden platform running from lower left to upper right across the frame. Its planks are a warm brown. Black square posts stand at the edges, and a black barrel sits at the far right end.
- **Pilings:** black vertical posts hold the deck above blue-green water. Front-left and right-rear posts are visible, and some reach the waterline.
- **Central block:** a solid, untextured black box hangs under the middle of the deck, roughly under the player's position and slightly toward the viewer. It extends down into the water and has no visible steps, ladder, or opening. This is most likely the "concrete square block" the request describes.
- **Deck fittings:** a small yellow item lies near the player's feet and a dark slot runs across the deck. A few low black cleats stand along the edges.
- **Figure:** a dark standing human figure on the deck, with a lantern-like yellow glint at the hand.
- **Shore (left):** pale sand, reed and grass clumps, bushes, a low stone or hedge wall, a dark rowboat on the beach, and a small dark boat near the shore. Rocks sit in the lower left.
- **Background:** calm blue sea, distant green-tan land and a hill.

**What looks wrong against the request**

The black central block under the deck is the thing the request calls strange. It is a solid, untextured box with no way up or down. The request says a ladder would be better, so it should be replaced with a ladder descending from the deck toward the water at the same location.

Also seen:
- A white outline triangle is drawn on the sand at the left, which looks like an overlay marker rather than scenery.
- The block is pure black, with no concrete texture, so it reads as a placeholder.

**Likely target**

The request most likely points at the central block below the deck of Narrow Pier (110713). I am fairly confident (about 80%) because it is the only down-related structure in the view and the room is the viewed one. The exact exit cell is a guess, since the picture does not show the room's exit list.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1409.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-17 by MAPEDIT.1460

A fresh request on the same room (MAPEDIT.1460, 2026-12-17) carries its ask; the page shows the new one only (FIX.791 step 6).

---
id: "MAPEDIT.1378"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "64163ee3217850b859dded985573021e"
requested_at: "2026-12-08T20:59:22Z"
closed: "2026-12-12"
---

# MAPEDIT.1378 — This room seems to have a water or even sea ambient sounds to it. There is no sea, there is just som

## Request and captured context

```json
{
  "context": {
    "current_room": "111408",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111408"
  },
  "created_at": "2026-12-08T20:59:22Z",
  "description": "This room seems to have a water or even sea ambient sounds to it. There is no sea, there is just some mention of the filthy water, whjich i btw cannot see on the scren",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 162232,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 353.2,
      "looking_down_degrees": 57.3,
      "position": [
        9170.52,
        46.44,
        709.22
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "64163ee3217850b859dded985573021e",
  "rooms": [
    {
      "authored": {
        "centre": [
          599,
          -78
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          599,
          -78,
          2.70295524597168
        ]
      },
      "key": "mume:13626326",
      "map_id": "111408",
      "mmapper_cell": [
        599,
        -78,
        0
      ],
      "name": "Black Brook in a Dark Mountainous Grove"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-08T20:59:29.176Z"
  }
}
```

## What the picture shows

**1. View:** The camera is high, about 46 units up, and looks almost straight north (heading 353°) tilted about 57° down. The player stands near the centre of the view, on the open ground, marked by a small brown figure with a cyan ring. The viewed room is room 111408, "Black Brook in a Dark Mountainous Grove".

**2. What is drawn:**
- **Ground:** Pale grey-beige, speckled with dark shadow patches, filling the centre and lower-right. Sandy, dusty tones run along the upper centre.
- **Near (south, bottom):** Dense olive-green tree canopy along the whole bottom edge, with some yellow-olive shrubs at the lower left.
- **West (left):** A large mass of olive trees on the left-centre. Far left, a dark grey cliff face rises.
- **North (far, top):** Dark grey rock slopes and cliff walls, with a sandy track or path leading up the centre. A narrow dark crevice runs down the upper right.
- **East (right):** A large pale boulder with olive moss, dark rocks at its base, pinkish-brown shrubs and a few small dry plants. Thin pale lines (likely path or room edges) cross the ground.
- **Props:** Several dark grey boulders scattered around the centre and left edge. No buildings, figures other than the player, or labels are visible.

**3. What looks wrong against the request:**
- **No water anywhere in the view.** The room is named "Black Brook", and the request mentions filthy water and sea-like ambience, yet there is no brook, pool, or water surface drawn. The ground in the middle should carry a dark, murky water channel or pool (the brook), not dry ground and stones. This is most likely the missing element.
- **Also seen:** Thin white lines and a dashed line cross the ground and may be path or boundary markers. Dark boulders sit on the ground without clear bases, and the ground near the bottom left looks dithered/noisy.

**4. Likely target:** Room 111408 (Black Brook in a Dark Mountainous Grove), probably its central ground area where the water should be. I am fairly confident (about 80%), since the room name and request both point to a missing brook, though I cannot confirm from the picture alone whether the water is simply absent from the map or hidden by the render.

_Read at intake on 2026-12-08 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1378.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

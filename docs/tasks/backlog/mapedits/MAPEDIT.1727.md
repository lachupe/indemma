---
id: "MAPEDIT.1727"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "37c7345f5a0e0c2f79937ca1ee5ba1d8"
requested_at: "2026-12-29T01:08:39Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "The reported view shows the acceptance line met"}
topic_plan: "self"
fast_check: "the module of the changed bake step or data file"
deep_check: "picture of the reported view on the new bake"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
user_word: {"quote": "Close all this tickets", "day": "2026-12-29", "source": "Hardening session, answering the list of six", "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-29"
---

# MAPEDIT.1727 — I am not sure i like it this way either. Why does it work here and not in tharbad?

## Request and captured context

```json
{
  "context": {
    "current_room": "3854",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3854"
  },
  "created_at": "2026-12-29T01:08:39Z",
  "description": "I am not sure i like it this way either. Why does it work here and not in tharbad?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 201556,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 87.8,
      "looking_down_degrees": 33.2,
      "position": [
        3008.99,
        31.52,
        -366.2
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "37c7345f5a0e0c2f79937ca1ee5ba1d8",
  "rooms": [
    {
      "authored": {
        "centre": [
          217,
          -12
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
          217,
          -12,
          0
        ]
      },
      "key": "mume:8172304",
      "map_id": "3854",
      "mmapper_cell": [
        217,
        -12,
        0
      ],
      "name": "By the Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T01:08:45.800Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks east (heading about 88°, close to the compass east) and tilts down about 33°, from a high vantage point. The viewed room is By the Gate (map id 3854), the room the player stands in.

**2. What is drawn:**
- **Ground:** A round patch of tan cobblestone-like pavement with ragged, broken edges, sitting on dark grey mottled terrain. It is a disc, not a square room tile.
- **Centre:** A dark brown upright object (a post, marker or figure, unclear) stands on the pavement. A small cyan ring lies at its base, probably a selection or position marker.
- **Far side (east, top of the picture):** A raised grey-brown wall block with a lighter top runs across the far edge of the disc. This is probably the thick-walled building the room text places to the east.
- **Near side (west, bottom):** The disc edge fades into dark terrain with no clear wall.
- **Left and right (north and south):** No walls, road edges or openings are clearly visible on either side. The room text says a road runs north and south, and the exits are north, south and west, but the pavement does not show those exits.
- **Other:** Faint grey blocks float above the far edge near the top centre.

**3. What looks wrong against the request:** The request asks why the room works here but not in Tharbad, and gives no explicit target shape. Compared with the room text, the pavement is a ragged disc with no road strip running north-south and no visible north or south openings, so it does not match a road-linked gate room. Also seen: the ragged, undefined edges of the disc, the floating grey blocks above the far edge, and the unexplained upright brown object in the centre.

**4. Likely target:** By the Gate, map id 3854 (mume:8172304), at high confidence. The pavement disc and the far-side wall are the most likely pieces the request points at. I cannot identify the Tharbad room from this context, because no Tharbad room is among the captured rooms.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The user has an answer why the gate opens here and not elsewhere, and the rule is the same at each gate

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1727.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Closed on the user's word, 2026-12-29. Fornost's gate cuts a hole in rock, building models get none; Tharbad's gate opens like a house on feat/gate-lids-1229. Not looked at again in the new build.

## Closed by the user, 2026-12-29

> Close all this tickets

Source: Hardening session, answering the list of six. Recorded by 46f91bd7-5e26-53a3-a65b-c0a9a926bf40.

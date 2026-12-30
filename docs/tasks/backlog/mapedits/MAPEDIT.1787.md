---
id: "MAPEDIT.1787"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c87e3b21f0787c550e7fb37c6149c205"
requested_at: "2026-12-30T00:11:04Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
reporter: "86c4c606"
track: "Hardening"
closed: "2026-12-30"
superseded_by: "FEAT.911"
---

# MAPEDIT.1787 — In combat we can time hits with our current weapon and choreograph the whole preparing for strike, g

## Request and captured context

```json
{
  "context": {
    "current_room": "1963",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1963"
  },
  "created_at": "2026-12-30T00:11:04Z",
  "description": "In combat we can time hits with our current weapon and choreograph the whole preparing for strike, getting very ready, landing a strike. just by knowing timings and state of the combat",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 190380,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 58.4,
      "looking_down_degrees": 30.9,
      "position": [
        1282.8,
        14.83,
        854.28
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "c87e3b21f0787c550e7fb37c6149c205",
  "rooms": [
    {
      "authored": {
        "centre": [
          107,
          -88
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
          107,
          -88,
          1.50602924823761
        ]
      },
      "key": "mume:1817310",
      "map_id": "1963",
      "mmapper_cell": [
        107,
        -88,
        0
      ],
      "name": "Quiet Fields"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:11:11.162Z"
  }
}
```

## What the picture shows

**View:** The camera stands high above and behind the player, looking northeast (heading 58.4°, with north at 0° and east at 90°) and tilted down about 31°. The player, Agronom, stands in the open field of room 1963, Quiet Fields, which is both the current and viewed room.

**What is drawn:**
- **Ground:** Open grassland in yellow-green, with tall grass tufts scattered across it.
- **Player:** Agronom stands centre-frame, in dark armour with a shield on the back. A cyan ring lies under the feet, marking the selected or fighting state.
- **Props and figures:** A brown fox lies to the right of the player, labelled "corpse of Brown fox". A butterfly floats at the right edge, labelled "Butterfly".
- **Trees:** Tall trees and dense foliage fill the left and upper-left. Red-trunked trunks stand at the top centre. Two dark rocks sit in the upper middle.
- **Overlays:** The "bug report" text box sits centre-bottom. The top-left panel shows HP 394/394, mana 93/93 and moves 148/148. The top-right minimap shows the local rooms and a "Black Altar" label. The bottom-left chat log shows the bash hitting the fox. The hotbar runs along the bottom.

**What looks wrong against the request:** Nothing in the terrain or rooms conflicts with the request, which asks for combat timing and state, not map changes. The combat display is the relevant part: the bash result shows "Your bash at a brown fox sends him sprawling", but no timing or combat-state readout is visible beside the player.

**Also seen:**
- The bug report text is truncated at the start.
- A lone "S" glyph floats on the grass at lower left.
- The minimap has long diagonal yellow lines leaving the map edge.

**Likely target:** Room 1963, Quiet Fields (mume:1817310), is the only captured room. I am fairly sure it is the viewed room. I am less sure the request calls for any map change at all; it reads more like a combat-feature or bug note.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- <Refine the request into observable outcomes before work.>

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1787.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Superseded 2026-12-30 by FEAT.911

The report is an idea for the combat animation; the user on 2026-12-30: File a ticket, rank it high

---
id: "MAPEDIT.1433"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b5bd06eed75777e93f663f65e9f18507"
requested_at: "2026-12-11T12:19:35Z"
landed: "f5a82fefba79 2026-12-12"
asked_user: "2026-12-16 f5a82fefba79 fba96166d4c22604 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.1433 — there is a winding stair up and also this pathway saying winding stair

## Request and captured context

```json
{
  "context": {
    "current_room": "5613",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5613"
  },
  "created_at": "2026-12-11T12:19:35Z",
  "description": "there is a winding stair up and also this pathway saying winding stair",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 83942,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 87.9,
      "looking_down_degrees": -8.3,
      "position": [
        4845,
        -8.06,
        512
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "b5bd06eed75777e93f663f65e9f18507",
  "rooms": [
    {
      "authored": {
        "centre": [
          329,
          -67
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          329,
          -67,
          -2
        ]
      },
      "key": "mume:8716606",
      "map_id": "5613",
      "mmapper_cell": [
        332,
        -71,
        0
      ],
      "name": "Underground Crypt"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-11T12:19:40.839Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly east (heading 87.9°) from about eye height, tilted down 8.3°, with a 72° field of view. The viewed room is 5613 "Underground Crypt" (the current and viewed room). The camera position in the context (4845, -8, 512) does not match that room's display position (329, -67, -2), so the camera may be in a different frame. Treat the room link as likely, not certain.

**What is drawn:**
- **Ahead (east, centre):** A rounded rock tunnel opening leads into a dark passage. A flight of pale stone steps climbs toward it, with an up-arrow "↑" on the lowest step. The label "Narrow Winding Stair, 1 storey up" floats over the steps.
- **Right (south side of the view):** A dark iron spiral staircase with a central pole and curved railing rises against the right wall to a higher landing.
- **Ground:** Rough, uneven grey-brown stone, darker toward the front.
- **Walls and ceiling:** Brown-grey mottled rock, forming a cave-like space.
- **Left:** A pale beige block or ledge at mid-height on the left wall, and a pale vertical pillar at the top-left edge.
- **Top right:** A large pale beige slab or beam sits high in the corner, cut off by the frame.

**What looks wrong against the request:** The request says there is a winding stair up and a pathway labelled "winding stair". The picture shows both: the spiral stair on the right and the steps in the tunnel carrying the label. The label on the plain steps reads "Narrow Winding Stair", so the two may be the same exit drawn twice, or the up exit is drawn as plain steps when it should be the spiral. I cannot tell which from the picture.

**Also seen:** The pale slabs on the left and top right look like floating or overlapping wall pieces that do not sit flush with the rock. The top-left pillar is partly cut off.

**Likely target:** Room 5613 "Underground Crypt" (map id 5613). Confidence: fairly high for the room, low to moderate for which exit the request means. The spiral stair and the labelled tunnel steps are the most likely pieces it points at.

_Read at intake on 2026-12-11 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1433.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Handoff

Branch temple/job-d-small (2026-12-11): question back with proof, no change; see <storage>/temple-deep-1211/job-d-notes.md (MAPEDIT.1433).
- 2026-12-11 the user's decision (asked in the session, recommended option): "5619 over 5613": move the Narrow Winding Stair 5619 straight above 5613 so the iron spiral IS the way up; one stair, no stone side passage. This reverses the 2026-12-08 "two cells off" placement of MAPEDIT.1179.
- Branch temple/job-e-stairs (2026-12-11): 5619 hand line at (329,-67,-1), straight over 5613 (tools/place_by_hand/east_temple_iron_stair.json); the way 5613 up / 5619 down reads "iron" from 5613's "A narrow cast-iron stair winds around an iron pole" (ADR 0330) and draws the iron spiral model (its imported piece now carries `way` winding/iron); the floor gems gem.temple-iron-stair-5613/-5619 dropped; rule test tests/test_gems.py (no floor gem stands a way's model). Open: 5619's trapdoor up to 5620 no longer stands over 5619 (5620 stays east of the Dark Hallway 5621; the cell over 5613 at the temple's storey is the Domed Chamber 103161's). Needs the bake and a look.
- 2026-12-11 the user's decision on the trapdoor 5619↔5620 (asked in the session, recommended option): "Keep the ground floor". 5620 and the Domed Chamber 103161 stay where they are; the trapdoor way from 5619 up to 5620 runs as a short shaft two cells east. No hand move for 5620.

---
id: "MAPEDIT.1278"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "69080fc3a052435194af9ba45fe907b9"
requested_at: "2026-11-28T00:52:32Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1278 — there is no exit west. Its a lake

## Request and captured context

```json
{
  "context": {
    "current_room": "14640",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14640"
  },
  "created_at": "2026-11-28T00:52:32Z",
  "description": "there is no exit west. Its a lake",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 156118,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 346.7,
      "looking_down_degrees": 41.1,
      "position": [
        5206.84,
        72.6,
        2223.04
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "69080fc3a052435194af9ba45fe907b9",
  "rooms": [
    {
      "authored": {
        "centre": [
          351,
          -172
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
          351,
          -172,
          9.95923900604248
        ]
      },
      "key": "mume:2354698",
      "map_id": "14640",
      "mmapper_cell": [
        351,
        -172,
        0
      ],
      "name": "Shadowy Lake"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:52:38.899Z"
  }
}
```

## What the picture shows

**1. View:** The camera sits high (height 72.6) and looks north-northwest (heading 346.7°), tilted about 41° down over the lake. The viewed room is 14640, "Shadowy Lake", and the cyan ring marker near the centre of the picture is probably its position, standing on the water.

**2. What is drawn:**
- **Ground and water:** Dark teal water fills the middle and left. A wide arm runs from the left edge across the upper half, and a second, smaller pool sits on the right. Pale mist bands drift over the water, mostly on the left and centre.
- **North (far):** Tan sandstone cliffs and ridges with scattered shrubs and trees.
- **Centre:** A sandstone ledge or islet with rocks and a few bushes, leaning up on the right of the marker. A thin brown pole stands in the water just above the marker.
- **South (near):** Pale sandy ground with dark olive bushes, a dense tree mass at lower right, and rock slabs at the bottom right.
- **West (left of view):** Water continues to the left edge, with mist. Sandy land and a bush cluster appear at lower left.
- **Labels, figures, doors, arrows:** None visible. No exit arrow or door glyph is drawn.

**3. What looks wrong against the request:** The request says there is no west exit because this is a lake. The picture is consistent with that: the water extends west across the left side. I see no west exit drawn, so nothing visibly contradicts it. Also seen: the brown pole in the water near the marker, and mist banks that could hide the shoreline's edge (both unclear, so treat as guesses).

**4. Likely target:** Room 14640 "Shadowy Lake" (key mume:2354698), which is the viewed room. Confidence is high for the room, moderate for the west-exit issue, since the image shows no exit glyph at all and the lower-left land could be a separate room.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/misty-west-1129, spec tools/place_by_hand/hand_20261129_misty_west.json (applied; one spec for the batch). No bake: shows after the coordinator's landing bake. Done. Hand side line mapedit-1278-shadowy-lake-west (sides_hand.json): Shadowy Lake 14640 west closed by brambles (thorns, as its north and east from the same words), against the tributary 14637. Undo: delete the line. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/misty-west-1129@219116b24, spec tools/place_by_hand/hand_20261129_misty_west.json (+ HS.781-783, sides line mapedit-1278-shadowy-lake-west); space_dump --against shows only the batch rooms and spaces; tests/test_specs_apply.py OK; waits for the coordinator's landing bake.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still, there is an exit!

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1278.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 14640 west closed by thorns line, but only 12 low thicket/tuft pieces; north and east have ~50 incl. trees. heights 'closed' lists n,e only Owed: a picture after the next bake (14640:side:west; if it reads open, the west side needs the forest body of the other two).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

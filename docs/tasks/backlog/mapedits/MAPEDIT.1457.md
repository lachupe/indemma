---
id: "MAPEDIT.1457"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "54f013c30dfa8bec2a092652e8618d4b"
requested_at: "2026-12-16T17:09:59Z"
follows: "MAPEDIT.1388"
verification: {"visual": "Entrance north from room 6559 renders as a proper fortress/tower entrance instead of a mismatched gate"}
topic_plan: "self"
fast_check: "unit/smoke tests for portal/entrance icon selection"
deep_check: "visual capture of room 6559 looking north after bake"
implementers: ["agy-ca702afd"]
landed: "fd6251fcd701 2026-12-20"
visual_proof: {"landed": "fd6251fcd701 2026-12-20", "scope": "c91e1c0634c590cfa548b12086677b77008f9a5875e07b770a5669ff9f7cbca8", "cameras": ["6559|5416.02:33.86:483.27:348.2:27.2"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1457/bb7eb0574fcdbc730db15b1534ba62d5fee78778fa61daaa9689615b4e01a30f-2026-12-24-6559-player.png", "<keep>/finds/after-pictures/MAPEDIT.1457/d025010086463949c7251265c46ccd01cea13a136cd4ac24329651d0658f0e90-2026-12-24-6559-overview.png"], "condition": "Entrance north from room 6559 renders as a proper fortress/tower entrance instead of a mismatched gate", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the lone stone arch/gate from the request is replaced by a proper stone tower entrance \u2014 6559-player.png shows a tall grey stone keep with an arched doorway, windows and ivy on the north side of the clearing, and 6559-overview.png shows the tower standing in the clearing centre."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1457 — WTF is this gate as an entrance??

## Request and captured context

```json
{
  "context": {
    "current_room": "6559",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6559"
  },
  "created_at": "2026-12-16T17:09:59Z",
  "description": "WTF is this gate as an entrance??",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 105532,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 348.2,
      "looking_down_degrees": 27.2,
      "position": [
        5416.02,
        33.86,
        483.27
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "54f013c30dfa8bec2a092652e8618d4b",
  "rooms": [
    {
      "authored": {
        "centre": [
          364,
          -63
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
          364,
          -63,
          2.8345787525177
        ]
      },
      "key": "mume:13373470",
      "map_id": "6559",
      "mmapper_cell": [
        364,
        -63,
        0
      ],
      "name": "Rock Hill"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-16T17:10:09.586Z"
  }
}
```

## What the picture shows

**View:** The camera looks roughly north (heading 348.2°, slightly west of north) from above, tilted down about 27°, with a 40° field of view. The player's figure stands near the centre of the picture, with a cyan selection ring on the ground under it. The viewed room is Rock Hill (6559), which is the only captured room, so the player most likely stands in it.

**What is drawn:**
- **Centre, far:** a free-standing grey stone arch (gate) with a rounded opening and a keystone, about two storeys tall. Its inner sides show shadow, and no wall runs off either side of it.
- **Ground:** pale sand-tan dirt with scattered small grey pebbles and dark dirt specks across the whole foreground.
- **Left, mid-distance:** a low stone wall of mixed grey and brown stones, partly broken, ending in a gap before the gate.
- **Right, mid-distance:** a short low grey stone wall fragment with two yellow-green shrubs beside it.
- **Right edge, near:** a large cluster of yellow-green and red-flowered bushes and grey rocks.
- **Left edge:** dense dark-green deciduous trees and bushes.
- **Background:** rolling green hill with conifers and scattered trees.
- **Figure:** one small brown humanoid figure directly in front of the arch.

**What looks wrong against the request:** The request asks about the gate as an entrance. The arch stands alone, with no wall connecting it to the stone walls on either side, so it reads as an isolated monument rather than a gateway in a boundary. The gap between it and the left wall is the main oddity.

**Also seen:** Two wall fragments end abruptly with no connection to anything. Several bushes and rocks sit at the edges as if placed on the edge of the room. These are visual observations only, and I cannot tell from the picture which exit the arch is meant to represent.

**Which pieces the request points at:** The arch in the centre of the view, in room Rock Hill (6559). I am fairly confident about the room, since it is the only captured room and is the viewed room. I am less sure which exit the gate is meant to mark, because the picture does not show exit arrows.

_Read at intake on 2026-12-16 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The entrance north from room 6559 into space:fortress renders with an appropriate fortress/tower entrance model rather than a mismatched gate.
- Capture rooms: 6559

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1457.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1457/bb7eb0574fcdbc730db15b1534ba62d5fee78778fa61daaa9689615b4e01a30f-2026-12-24-6559-player.png
- <keep>/finds/after-pictures/MAPEDIT.1457/d025010086463949c7251265c46ccd01cea13a136cd4ac24329651d0658f0e90-2026-12-24-6559-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

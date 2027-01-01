---
id: "MAPEDIT.1826"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "203917322bdd92866a198ec64a708f50"
requested_at: "2026-12-30T21:53:04Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "self"
fast_check: "the focused tests on the branch"
deep_check: "the request camera after the bake"
reporter: "86c4c606"
landed: "bfc1280a2243 2026-12-31"
visual_proof: {"landed": "bfc1280a2243 2026-12-31", "scope": "1ebf3f9f656b89b28cfb08d67ed442a8a35e58ccd4480190013c22b0c0b3ccf9", "cameras": ["21957|6352:1.55:1777.7:89.6:-1.1"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1826/de88014e4ac5087c951ffae451a62b88bbb5fbe462cff60a03ec155d1cd7dcfc-2027-01-01-21957-player.png", "<keep>/finds/after-pictures/MAPEDIT.1826/83eb2bd324b2c9c843596a0208923151cc40cf87d438556c6fe20d89ceeece2f-2027-01-01-21957-overview.png"], "condition": "Check every requested change in the reported room and inspect the whole room", "head": "7905a77fa82959a10b1dc2a5e556a89c298800b7", "reason": "yes: the window that was not elven is gone, no window stands on any side seen (MAPEDIT.1826/21957-player, MAPEDIT.1827/21957-player)"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes"]
review: {"reviewer": "a97c951517ec37e07", "model": "opus", "day": "2027-01-01", "sha": "f4a78ddde9e5", "verdict": "land", "check": ["test_lorien_rooms.py", "test_side_compose.py"], "source": "<storage>/topics/town-reports-1231/REVIEW-landed2.md", "landed": "bfc1280a2243 2026-12-31", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
closed: "2027-01-01"
---

# MAPEDIT.1826 — Is this elven window???

## Request and captured context

```json
{
  "context": {
    "current_room": "21957",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "21957"
  },
  "created_at": "2026-12-30T21:53:04Z",
  "description": "Is this elven window???",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "2981db33a020ea39c8385db547ae6000a53d3fdffe999cb2eb92f01c1fb048fd",
    "source": "map"
  },
  "picture": {
    "bytes": 191338,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 89.6,
      "looking_down_degrees": -1.1,
      "position": [
        6352,
        1.55,
        1777.7
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "203917322bdd92866a198ec64a708f50",
  "rooms": [
    {
      "authored": {
        "centre": [
          423,
          -146
        ],
        "frame": "space:peleryn-of-the-guards",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:lorien",
        "position": [
          423,
          -146,
          0
        ]
      },
      "key": "mume:10019152",
      "map_id": "21957",
      "mmapper_cell": [
        423,
        -146,
        0
      ],
      "name": "Peleryn of the Guards"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T21:53:27.916Z"
  }
}
```

## What the picture shows

**View:** The camera stands near floor level (height about 1.5) and looks east (heading 89.6, about 90°), tilted very slightly down. The viewed room is 21957, Peleryn of the Guards, the current room. The view is probably a wall or fence on the east side of that room, but only this room is captured, so that is a guess.

**What is drawn:**
- **Ground (near, bottom):** grey-tan flagstone or cobble paving, with a low dark kerb or ledge at the foot of the wall.
- **Wall (far, centre, full width):** a tall fence or palisade of vertical pale grey-brown wooden planks, with a light horizontal cap beam along the top. It runs across the whole picture.
- **Windows (two, in the wall):** rectangular openings with pale, flat, white-grey frames. Through the left one is a yellow-brown tree trunk and green. Through the right one is green foliage and a glimpse of sky.
- **Sign (centre, mid-height):** a dark brown wooden board hung between two rough log posts set on the paving.
- **Benches (near, foreground):** two pale stone benches, one left and one right, on the paving.
- **Right side:** a green grassy slope or bank rising behind a low kerb.
- **Beyond the wall (top):** yellow-leaved trees and blue sky.
- **Left edge:** a large pale tree trunk.
- **Labels:** none in the 3D view. A bug-report text box is open at the bottom with "Is this elven window???".

**What looks wrong against the request:** The two openings in the fence at the centre of the view are plain rectangles with flat pale frames. They are not arched, pointed or ornate, so they do not read as elven windows. The request asks whether this is an elven window, which suggests the player expects a carved or arched elven style. This is what the picture shows, not a confirmed defect.

**Also seen:** The windows are set into a plank fence rather than a stone or timber building wall, so they read as holes cut in a fence. The sign stands in front of the wall, not attached to it.

**Likely target:** Room 21957 (Peleryn of the Guards), the viewed room, with the two window pieces on its east wall as the probable subject. Confidence is high for the room and moderate for the windows, since only one room was captured.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- No window that is not elven stands at 21957.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1826.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-31 · 25ef9db198ff · independent reviewer of the Lorien branches

- reviewer: independent reviewer of the Lorien branches
- model: opus
- day: 2026-12-31
- sha: 25ef9db198ff
- verdict: land
- check: test_lorien_rooms.py
- remaining: the look at the baked world
- source: <storage>/topics/lorien-1230/REVIEW-3.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Verification 2027-01-01: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1826/de88014e4ac5087c951ffae451a62b88bbb5fbe462cff60a03ec155d1cd7dcfc-2027-01-01-21957-player.png
- <keep>/finds/after-pictures/MAPEDIT.1826/83eb2bd324b2c9c843596a0208923151cc40cf87d438556c6fe20d89ceeece2f-2027-01-01-21957-overview.png

## Independent review 2027-01-01 · f4a78ddde9e5 · a97c951517ec37e07

- reviewer: a97c951517ec37e07
- model: opus
- day: 2027-01-01
- sha: f4a78ddde9e5
- verdict: land
- check: test_lorien_rooms.py, test_side_compose.py
- source: <storage>/topics/town-reports-1231/REVIEW-landed2.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

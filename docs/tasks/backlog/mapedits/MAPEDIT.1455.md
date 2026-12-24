---
id: "MAPEDIT.1455"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "473203ed09a341abaeed5c900fbe8014"
requested_at: "2026-12-16T17:08:37Z"
follows: "MAPEDIT.1385"
verification: {"visual": "House at 3029 sized appropriately"}
topic_plan: "self"
fast_check: "place_by_hand.py check + test_specs_apply"
deep_check: "quick_gate --landing + bake + visual check"
implementers: ["agy-ca702afd"]
landed: "0a09419d7406 2026-12-20"
visual_proof: {"landed": "0a09419d7406 2026-12-20", "scope": "14b64d8a4a9b78b16871aecec419e0e02d56783e9e4eb8dd7a7349bf4f687648", "cameras": ["3029|2549.8:6.92:692.66:208.8:14.3"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1455/8d2b5e236c0367144bc8207fdbb61c89faef569fd5756e80208d23cf0c895f4b-2026-12-24-3029-player.png", "<keep>/finds/after-pictures/MAPEDIT.1455/7096527850f593cacf3bcc08c7603e97522b02793818573b00f81c4cf463dd8b-2026-12-24-3029-overview.png"], "condition": "House at 3029 sized appropriately", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the farm house at 3029 is now at full size \u2014 3029-player.png (same pose as the request) shows the thatched cottage much wider than before, about 1.7 times its old width and taller than the player, and 3029-overview.png shows the enlarged house in its farm plot."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1455 — The house is too small

## Request and captured context

```json
{
  "context": {
    "current_room": "3029",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3029"
  },
  "created_at": "2026-12-16T17:08:37Z",
  "description": "The house is too small",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "4379b54355cfab0849d82025f365675ff56024773ce1e650e7f08b1c4215bfae",
    "source": "map"
  },
  "picture": {
    "bytes": 106518,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 208.8,
      "looking_down_degrees": 14.3,
      "position": [
        2549.8,
        6.92,
        692.66
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "473203ed09a341abaeed5c900fbe8014",
  "rooms": [
    {
      "authored": {
        "centre": [
          185,
          -79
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
          185,
          -79,
          0.67531418800354
        ]
      },
      "key": "mume:517309",
      "map_id": "3029",
      "mmapper_cell": [
        185,
        -79,
        0
      ],
      "name": "In a Farm"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-16T17:08:43.888Z"
  }
}
```

## What the picture shows

**View:** The camera looks south-southwest (heading 208.8°) from above and in front, tilted down about 14°, with a 40° field of view. The player stands on open ground in the viewed room, 3029 "In a Farm", next to the house. The camera's stated position is far from the room's display position, so the room identification rests mainly on the viewed-room field.

**What is drawn:**
- **Centre-left, the house:** a single-storey thatched cottage with a dark, grey-brown thatch roof, dark timber frame and walls, and wide low openings with grey panes. A small chimney sits on the far right end of the roof. It spans roughly three player-widths and its roof reaches about one and a half player heights.
- **Player:** a dark-clothed figure standing just right of and in front of the house, on a cyan ring marker.
- **Ground:** pale olive-tan dirt around the house, with a faintly lighter flat patch under and beside it. Grass lies beyond.
- **Right and far:** a long wooden rail fence running from the middle distance to the right edge, with a second fence on the far right.
- **Far centre:** a small white-walled building with a red door and a thatched hut beside it.
- **Foreground corners:** dark triangular leaf shrubs at bottom-left and right, and rocks at the bottom-right edge.
- **Labels:** "The Barrow-downs", "The Old Forest", and a small "bush" label near the hedge at the right.

**What looks wrong against the request ("The house is too small"):** The house looks low and short beside the player. The request gives no target size, so whether it is too small cannot be judged from the picture alone. Assuming the request means the house should be larger, it should be made bigger in footprint and height, not just widened.

**Also seen:** the lighter flat patch under the house extends past its footprint, which may be a stray floor or ground plate. The house's windows look semi-transparent.

**Likely target:** Room 3029, "In a Farm" (key mume:517309), the house in the viewed room. Confidence is moderate: the request and the viewed room agree, but the house could be a separate piece.

_Read at intake on 2026-12-16 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- House at room 3029 is sized appropriately via place_by_hand.py.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1455.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1455/8d2b5e236c0367144bc8207fdbb61c89faef569fd5756e80208d23cf0c895f4b-2026-12-24-3029-player.png
- <keep>/finds/after-pictures/MAPEDIT.1455/7096527850f593cacf3bcc08c7603e97522b02793818573b00f81c4cf463dd8b-2026-12-24-3029-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

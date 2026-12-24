---
id: "MAPEDIT.1468"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5d6272b58dc84eb10264eff639df4b6d"
requested_at: "2026-12-17T22:10:39Z"
verification: {"visual": "Reported room is normal size"}
topic_plan: "self"
fast_check: "place_by_hand.py check + test_specs_apply"
deep_check: "quick_gate --landing + bake + visual check"
implementers: ["agy-ca702afd"]
landed: "4d0c9836cb13 2026-12-20"
visual_proof: {"landed": "4d0c9836cb13 2026-12-20", "scope": "089f6cf3945adb5a66e4151f5889a03e5cd6012491582faf7f3a52d4930263f5", "cameras": ["37201|1625.25:193.48:2763.25:2.4:54.1"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1468/12058842e72b6ca666c6096c89a1a223eaa50c3ffac8aafa7b65f751483f9918-2026-12-24-37201-player.png", "<keep>/finds/after-pictures/MAPEDIT.1468/6dd8d48e97de938b8de44cf004705014af8332634a95794f7f1fbe9a5de03ff1-2026-12-24-37201-overview.png"], "condition": "Reported room is normal size", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: room 37201 is now normal size: 37201-player and 37201-overview show the lit room the player stands in as one square cell with its walls all round (top right of each picture), about the width of the stub room south of the long hall, where the request picture had the player in a long hall many cells long (D to A). The walls and floor of the lit room read clearly in both pictures although the cave around is dark."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1468 — this room MUST be of normal size, at least not much

## Request and captured context

```json
{
  "context": {
    "current_room": "37201",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "37201"
  },
  "created_at": "2026-12-17T22:10:39Z",
  "description": "this room MUST be of normal size, at least not much",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 20906,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 2.4,
      "looking_down_degrees": 54.1,
      "position": [
        1625.25,
        193.48,
        2763.25
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "5d6272b58dc84eb10264eff639df4b6d",
  "rooms": [
    {
      "authored": {
        "centre": [
          128,
          -202
        ],
        "frame": "space:moria",
        "size": [
          1,
          5
        ],
        "storey": 14
      },
      "display": {
        "frame": "space:moria",
        "position": [
          128,
          -202,
          14.5
        ]
      },
      "key": "mume:7771581",
      "map_id": "37201",
      "mmapper_cell": [
        127,
        -193,
        0
      ],
      "name": "Chamber of Mazarbul"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T22:10:47.040Z"
  }
}
```

## What the picture shows

**View:** The camera looks almost due north (heading 2.4°) from above and well up, tilted about 54° down. The scene is dark, with the surrounding rock and unlit ground near black. The viewed room is most likely Chamber of Mazarbul (map id 37201). The captured data places it at the far end of a large camera offset, so this is a guess, not confirmed.

**What is drawn:**
- **Centre-left, the probable viewed room:** a small square chamber with grey-brown brick walls and a brick floor. A downward arrow sits on its north wall near the top. A dark doorway or gap is at its south side, and a short opening joins it to the long corridor on its east.
- **Right of centre:** a long north-south hall with pale grey tiled floor, bounded by low stone walls. Gold labels "D" (north-east, near a side room) and "A" (south-east) are drawn in the view.
- **Top-right:** a small side room with a downward arrow, joined to the hall by a short opening.
- **Upper-left:** a long east-west corridor with brick floor, scattered rubble or dark pits, and a dark wavy strip across its floor.
- **Bottom-left:** a large room with an upward arrow and a wavy dark path along its inner edge.
- **Bottom-centre:** a wall section with openings running along the bottom edge.
- No figures are visible. Walls are light grey-stone and mostly clean.

**What looks wrong against the request:** The request says the room must be of normal size and not much smaller. The small chamber is about 135 px wide, against roughly 110 px for the hall. It looks slightly wider than the corridor, not undersized, so I cannot confirm the size complaint from the picture alone. If the complaint is that it is too small, the room is likely the one to compare against the hall width.

**Also seen:** The walls of the small chamber have a visible seam where they meet the hall. The dark wavy strip in the upper corridor reads as a floor feature, not an exit.

**Likely target:** Chamber of Mazarbul (37201), the small brick room in the centre-left, at medium confidence (about 60%). The reason is the downward arrow and its position near the view centre. Confidence is low on the size point itself.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- The reported room is sized to normal size via place_by_hand.py.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1468.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1468/12058842e72b6ca666c6096c89a1a223eaa50c3ffac8aafa7b65f751483f9918-2026-12-24-37201-player.png
- <keep>/finds/after-pictures/MAPEDIT.1468/6dd8d48e97de938b8de44cf004705014af8332634a95794f7f1fbe9a5de03ff1-2026-12-24-37201-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

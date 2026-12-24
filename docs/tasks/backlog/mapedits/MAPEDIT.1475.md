---
id: "MAPEDIT.1475"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "de7af80089579c1d9c11df62fabeec83"
requested_at: "2026-12-18T22:50:22Z"
verification: {"visual": "Lake water visible at On the Shore of a Lake 606"}
topic_plan: "self"
fast_check: "place_by_hand.py check + test_specs_apply"
deep_check: "quick_gate --landing + bake + visual check"
implementers: ["agy-ca702afd"]
landed: "01bdd0946b37 2026-12-19"
visual_proof: {"landed": "01bdd0946b37 2026-12-19", "scope": "99ada8fe110424f0e35260ee4cf90fc2b844f914905f8850fc3c11cbc043bb22", "cameras": ["606|162.09:43.16:400.29:6.6:33.9"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1475/573ec709e6057c2c16e3c8487e8e919c45669f21bd6ecb1cbc7fb1bd91333c15-2026-12-24-606-player.png", "<keep>/finds/after-pictures/MAPEDIT.1475/f6b133f37efbb5db140f5dd8f099473b6a92aca0f065decd9e82af35c06d4d91-2026-12-24-606-overview.png"], "condition": "Lake water visible at On the Shore of a Lake 606", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: lake water is visible in the natural rock-rimmed pond at the lower centre of 606-player.png (room 606) and at the centre of 606-overview.png; the request picture's bare cliff basin now has an open water-filled lake beside it."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1475 — and where it the lace, btw?

## Request and captured context

```json
{
  "context": {
    "current_room": "606",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "606"
  },
  "created_at": "2026-12-18T22:50:22Z",
  "description": "and where it the lace, btw?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 278406,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 6.6,
      "looking_down_degrees": 33.9,
      "position": [
        162.09,
        43.16,
        400.29
      ]
    },
    "format": "webp",
    "height": 1080,
    "width": 1920
  },
  "request_id": "de7af80089579c1d9c11df62fabeec83",
  "rooms": [
    {
      "authored": {
        "centre": [
          36,
          -58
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
          36,
          -58,
          3.99286675453186
        ]
      },
      "key": "mume:11862807",
      "map_id": "606",
      "mmapper_cell": [
        36,
        -58,
        0
      ],
      "name": "On the Shore of a Lake"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "10947ad3",
    "client_version": "0.2.3",
    "world_key": "",
    "received_at": "2026-12-18T22:50:30.729Z"
  }
}
```

## What the picture shows

**View:** The camera sits south-east of the viewed room (map 606) and looks north-west-ish, heading about 7° (almost north), tilted down about 34°. The viewed room is near the centre of the picture, so the player is probably in or beside room 606.

**What is drawn:**
- **Centre:** a small, dark blue pool of water, sunk into the ground, with a dark shadowed edge at its south side. Its banks are sandy, layered brown-grey walls.
- **North of the pool (far):** a raised, pale yellow-green grassy area with tall grass and a few dark trees. A dark tree sits on the grass near the centre-right.
- **East and south-east (right and near):** a long, curved sand-coloured bank or cliff running south-east, then down toward the bottom right. Beyond it are grey boulders, rocks and dense dark-green trees.
- **West and south-west (left and near):** open, dry, light-brown ground with scattered conifers, shrubs and bushes. A row of small grey stepping stones runs south-west from the pool's south edge.
- **Near the pool, south-east:** a palm-like tree and a small figure or marker.
- **Bottom centre:** a wooden gate or frame.
- **Top left:** a low stone wall and a yellow line/path.

**What looks wrong against the request:**
- The request asks where the lake is. The only water is one small pool, sunk into a sandy cut, not a broad lake. It is in the centre of the view, just north-west of the viewed room's position, so the lake is probably this pool (guess).
- **Also seen:** blue arrows and red X markers float over the ground, including a blue up/down arrow beside the pool (left of centre), a blue arrow to the far left, and several red X's. These stand for exits or flags, not map geometry. Sand banks have hard, sharp edges and look like cut walls; the grass patch looks like a separate raised slab.

**Likely target:** The pool near the centre, in room 606 "On the Shore of a Lake" (map id 606). I am fairly sure about the room (roughly 70%), since the pool is central and matches the room's name, but I cannot confirm its size or extent from the picture.

_Read at intake on 2026-12-19 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Lake water is visible at On the Shore of a Lake (606) matching the room's name and surroundings.

Capture rooms: 606

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1475.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1475/573ec709e6057c2c16e3c8487e8e919c45669f21bd6ecb1cbc7fb1bd91333c15-2026-12-24-606-player.png
- <keep>/finds/after-pictures/MAPEDIT.1475/f6b133f37efbb5db140f5dd8f099473b6a92aca0f065decd9e82af35c06d4d91-2026-12-24-606-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

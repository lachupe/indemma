---
id: "MAPEDIT.1465"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f5bb0d02ef5df6f3331199eb725f99d6"
requested_at: "2026-12-17T21:40:16Z"
follows: "MAPEDIT.1245"
verification: {"visual": "Looking east from room 1647 in the Grey Havens shows land rather than sea"}
topic_plan: "self"
fast_check: "unit/smoke tests for coast/sea classification or displaced patch sea mask"
deep_check: "visual capture of room 1647 looking east after bake"
implementers: ["873b9f1d-310f-45ef-867d-815f00dfdacd", "agy-ca702afd"]
landed: "29638f99f894 2026-12-20"
visual_proof: {"landed": "29638f99f894 2026-12-20", "scope": "da6c9f60e65bad6d15a384d56359513cd144a0ccc7a0d53ef30433425773c558", "cameras": ["1647|-188.67:85.67:856.47:91.3:14.3"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1465/f017ac100b3fa7079127fe572abbec88cca7cfc37effe96833fa4bbfba67a73a-2026-12-24-1647-player.png", "<keep>/finds/after-pictures/MAPEDIT.1465/b2fff539c8792cad39de4097476c246b2f3948c537b1fcd0695758c9c86e0daf-2026-12-24-1647-side-east.png", "<keep>/finds/after-pictures/MAPEDIT.1465/4d9be889a8e63aec16f0bf70f2dda921b839451b0ab3c0976e27908e2629f607-2026-12-24-1647-overview.png"], "condition": "Looking east from room 1647 in the Grey Havens shows land rather than sea", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: looking east from room 1647 the sea is replaced by land \u2014 1647-side-east shows the paved town quay and buildings east of the room, and 1647-player/1647-overview show continuous beige land east of the harbour where the request picture had open sea with the city writings over it"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1465 — Why the hell east is a sea? There is land! see the writings - thats cities!

## Request and captured context

```json
{
  "context": {
    "current_room": "1647",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1647"
  },
  "created_at": "2026-12-17T21:40:16Z",
  "description": "Why the hell east is a sea? There is land! see the writings - thats cities!",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 110810,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 91.3,
      "looking_down_degrees": 14.3,
      "position": [
        -188.67,
        85.67,
        856.47
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "f5bb0d02ef5df6f3331199eb725f99d6",
  "rooms": [
    {
      "authored": {
        "centre": [
          35,
          -89
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          35,
          -89,
          0
        ]
      },
      "key": "mume:7638052",
      "map_id": "1647",
      "mmapper_cell": [
        35,
        -89,
        0
      ],
      "name": "Light Jetty"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T21:40:22.628Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks east (heading 91.3°, so north is to the left of the view and south to the right). It is elevated and tilted down about 14° over open water, with a 40° field of view. The viewed room is Light Jetty (1647), which sits at the Grey Havens. The Jetty is most likely the brown wooden dock at the lower-left edge of the island, but this is a guess.

**2. What is drawn:**
- **Centre:** A grey-roofed harbour town on a low island: many white or grey buildings, a tall spire or tower with trees, a small square, and a brown wooden jetty with a small boat on the south-west side.
- **Left (north) and near-left:** A large beige, flat slab of ground with a dark drop-off edge, plus a striped hatch texture across the surface. A pagoda-like tower stands in the bottom-left foreground.
- **Right (south) and far right:** Further beige slabs with striped texture and black vertical side faces, stepping out into the water.
- **Water:** Most of the frame is open sea with a wavy surface.
- **Labels in the sky:** Fornost, Bree, Dol Guldur, Moria, Carach-ish name (partly unreadable), Tharbad, Isengard, The Old Forest, and The Grey Havens.

**3. What looks wrong against the request:**
- East of the Grey Havens the frame shows only water. The request says there is land with cities there, and the labels Tharbad, Isengard, Moria and Dol Guldur are drawn over empty sea with no rooms or ground beneath them.
- The beige slabs look like flat floor tiles floating above the sea, with black sides, not like continuous terrain.

**Also seen:** Striped hatch patterns on the slabs suggest unfilled or placeholder ground. Gaps separate the slabs. The black drop-off edges look like missing walls.

**4. Likely pieces:** The eastern rooms and cities beyond the Grey Havens, which are not among the captured rooms. Only Light Jetty (1647) was captured, so the cities cannot be identified from the context. Confidence that the problem is missing eastern terrain is moderate; confidence that the viewed room is 1647 is moderate.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Looking east from room 1647 in the Grey Havens shows land rather than open sea where inland/city areas lie.
- Capture rooms: 1647

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1465.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Root cause (2026-12-19)

Covered by FIX.1288: the frame land's far plane turned the whole east side to sea from one sea point on the border (the north-east water band of the Grey Havens' frame). Fixed in the game's FrameLand.add_far() on branch claude/mapedit-1471-1470-1465-973457; no hand line written. Picture after the package bake: 1647 looking east.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1465/f017ac100b3fa7079127fe572abbec88cca7cfc37effe96833fa4bbfba67a73a-2026-12-24-1647-player.png
- <keep>/finds/after-pictures/MAPEDIT.1465/b2fff539c8792cad39de4097476c246b2f3948c537b1fcd0695758c9c86e0daf-2026-12-24-1647-side-east.png
- <keep>/finds/after-pictures/MAPEDIT.1465/4d9be889a8e63aec16f0bf70f2dda921b839451b0ab3c0976e27908e2629f607-2026-12-24-1647-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

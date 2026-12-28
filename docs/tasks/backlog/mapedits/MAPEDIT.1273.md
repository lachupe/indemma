---
id: "MAPEDIT.1273"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d1c4ab2d33c46f36ae93254c94684c85"
requested_at: "2026-11-28T00:46:07Z"
covered_by: "FIX.797"
implementers: ["12 map-edit re-fixes: check and finish", "98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification", "e01a0d35-53a7-47bd-8a75-b9555a131ccf", "mapedit refix 1227"]
landed: "b94300a68422 2026-12-28"
landed_work: "fc6e82554135"
review: {"reviewer": "refix-reviewer-1227", "model": "opus", "day": "2026-12-27", "sha": "b94300a684", "verdict": "land", "remaining": "bake; place_by_hand check at landing; picture 14881 (land rises behind, the back may sit in the hill)", "source": "<storage>/verify-queue/refix-1227/review-opus-1227.md", "topic": {}, "recorded_by": "e01a0d35-53a7-47bd-8a75-b9555a131ccf", "landed": "b94300a68422 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.1273 — the building to the east is long, rectangular, stretches to the east

## Request and captured context

```json
{
  "context": {
    "current_room": "14881",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14881"
  },
  "created_at": "2026-11-28T00:46:07Z",
  "description": "the building to the east is long, rectangular, stretches to the east",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 208664,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0.2,
      "looking_down_degrees": 26.1,
      "position": [
        5087.87,
        36.67,
        1998.35
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "d1c4ab2d33c46f36ae93254c94684c85",
  "rooms": [
    {
      "authored": {
        "centre": [
          344,
          -157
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
          344,
          -157,
          2.50169825553894
        ]
      },
      "key": "mume:5584062",
      "map_id": "14881",
      "mmapper_cell": [
        344,
        -157,
        0
      ],
      "name": "Outside a Woodhall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:46:15.302Z"
  }
}
```

## What the picture shows

**View:** The camera is elevated and tilted about 26° down, looking north (heading 0.2°) across the scene. The viewed and current room is 14881, "Outside a Woodhall" (mume:5584062), the only captured room.

**What is drawn:**
- **East (right of view, mid-distance):** A timber cottage with a shingled, steep gabled roof, a stone lower storey, and a half-timbered front with a small window. Its front door faces the camera (south). A chimney sits at the back left of the roof. A dirt path curves from its front toward the lower right.
- **Foreground centre:** A large grey boulder with green moss patches, a grassy green patch below it, and scattered small rocks.
- **Centre:** A small figure standing on a teal ring marker. Scattered trees and shrubs fill the middle ground.
- **West (left):** A line of grey rocks and low bushes running diagonally toward the foreground. Beyond it, open pale ground.
- **North (far):** A brown-grey hill ridge with a boulder on top. Green meadow lies beyond it at the top left. Rocky slopes rise at the top right.
- **East (far right):** Dense dark-green forest and bushes with a rock face beside the cottage.

**What looks wrong against the request ("the building to the east is long, rectangular, stretches to the east"):**
- The cottage at the east side of the room looks roughly square in footprint, with its gable facing the camera. It does not clearly read as a long building stretching east-west. Its length appears to run front to back (north-south), not east. This is a visual judgement; the exact footprint is hard to confirm from this angle.

**Also seen:**
- A faint checkered or dotted patch on the ground left of centre (around the middle of the picture) and another grey dotted patch next to the boulder. These may be texture or overlap artifacts.
- A small dark figure or stump at the upper right near the rocks.

**Likely target:** Room 14881, "Outside a Woodhall". Confidence is high for the room itself. The cottage is most likely a single prop on this room, not a separate room. Confidence that the request refers to this cottage is moderate, since it is the only building in view.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> no building

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1273.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-24: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: a log building now stands east of 14881, but it is short and lies with its long side north-south, broadside to the room; it does not stretch to the east (14881-close and 14881-overview look east)

Look at: room 14881, the building to the east, its long axis

Pictures:
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1273/14881-player.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1273/14881-play-east.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1273/14881-side-east.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1273/14881-overview.png
- <storage>/verify-queue/deepseek-1224/b31/MAPEDIT.1273/14881-close.png

## Rework 2026-12-24: checked again, send back for re-fixing

Checked by the verification session on main 8cbc59f499. Right now: a log building stands east of the room, where "no building" was reported. Still wrong: it is a small cabin whose longer side runs north-south. The words ask for a long rectangular building stretching to the east: turn it and lengthen it.

## Note 2026-12-24

Refix on mapedit/refix-e-1224 @ c159384002. User: "the building to the east is long, rectangular, stretches to the east". Cause: the rule picked a cabin wider than deep, and a front model is only scaled uniformly. Change: Barn.glb (timber under thatch, door in the gable), box 8 across by 14 deep, centred, beyond the east line of 14881; nothing north, south or west; exits unchanged. Unchecked: Godot, tests, gate, bake, screenshots, the place_by_hand Godot probe; which end of the GLB faces 14881. Picture: from 14881 looking east, a narrow gable with double doors, the long roof running away east.

## Independent review 2026-12-27 · b94300a684 · refix-reviewer-1227

- reviewer: refix-reviewer-1227
- model: opus
- day: 2026-12-27
- sha: b94300a684
- verdict: land
- remaining: bake; place_by_hand check at landing; picture 14881 (land rises behind, the back may sit in the hill)
- source: <storage>/verify-queue/refix-1227/review-opus-1227.md
- recorded_by: e01a0d35-53a7-47bd-8a75-b9555a131ccf

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

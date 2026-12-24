---
id: "MAPEDIT.1470"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8c3fb316bb95b09526d9282092b97a8d"
requested_at: "2026-12-17T22:18:17Z"
verification: {"visual": "Chasm trail room 60842 keeps an open chasm side along the ledge rather than a closed cave wall with windows"}
topic_plan: "self"
fast_check: "unit/smoke tests for chasm trail open-side rule"
deep_check: "visual capture of room 60842 after bake"
implementers: ["agy-ca702afd"]
landed: "0d6d74ced3ac 2026-12-20"
visual_proof: {"landed": "0d6d74ced3ac 2026-12-20", "scope": "8fbcf8df78ab6ef2711019508e8a2488def5c3a88674c13a98d2605c0d267c26", "cameras": ["60842|5197.78:7.12:2470.66:140.1:33.4"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1470/8453e7db0051e278627609fff6c6f2b2d0ac29c620f7c98ebc7e674a2b6ddec6-2026-12-24-60842-player.png", "<keep>/finds/after-pictures/MAPEDIT.1470/dbcd6b2e31f39e39e945bcd60d48d5112b2b64f0d519bfcfa2f8a75006cf9eb8-2026-12-24-60842-down.png", "<keep>/finds/after-pictures/MAPEDIT.1470/ca076665f5853e1064dd8058cb1c3aacfc4f2575852192b7e6258ba8986ecbf7-2026-12-24-60842-overview.png"], "condition": "Chasm trail room 60842 keeps an open chasm side along the ledge rather than a closed cave wall with windows", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: room 60842 is a chasm trail with the chasm open along the side of the ledge all along \u2014 60842-player shows the descending trail along the cliff with the open black chasm on its right the full length to the DEATH FALL bridge, 60842-down shows the drop over the ledge, 60842-overview shows the trail ledge rimmed by the chasm"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1470 — this is broken now :(( This is a chasm trail, trail going down like on the ledge. Right now it looks

## Request and captured context

```json
{
  "context": {
    "current_room": "60842",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "60842"
  },
  "created_at": "2026-12-17T22:18:17Z",
  "description": "this is broken now :(( This is a chasm trail, trail going down like on the ledge. Right now it looks like a  path in the cave with rare windows into the chasm. Chasm should be a side all the time",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 55844,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 140.1,
      "looking_down_degrees": 33.4,
      "position": [
        5197.78,
        7.12,
        2470.66
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "8c3fb316bb95b09526d9282092b97a8d",
  "rooms": [
    {
      "authored": {
        "centre": [
          352,
          -191
        ],
        "frame": "space:dunland",
        "size": [
          1,
          1
        ],
        "storey": -5
      },
      "display": {
        "frame": "space:dunland",
        "position": [
          352,
          -191,
          -3.3333261013031
        ]
      },
      "key": "mume:16551680",
      "map_id": "60842",
      "mmapper_cell": [
        352,
        -197,
        0
      ],
      "name": "Chasm Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T22:18:25.044Z"
  }
}
```

## What the picture shows

**View:** The camera looks southeast (heading 140°) and down about 33°, from high above the trail. The viewed room is Chasm Trail (map id 60842), and the player marker (cyan ring) stands on it, near the centre-left of the picture.

**What is drawn:**
- **Ground:** Dark brown-grey rock. The trail is a lighter, pale stone strip running from the player's position toward the lower right, then bending toward the far right.
- **Walls:** A tall, curved pale rock wall rises just behind and right of the player, forming a bank. On the far left, a pinkish-brown ridge wall runs diagonally across the top-left.
- **Right side of trail:** A large dark rounded rock mass fills the right side near the trail. A dark opening is visible only as a small hole in its face.
- **Chasm:** Black void fills the top right and the far background. A dark pit sits at the bottom centre.
- **Water:** A blue-green pool or ice-like surface lies on the upper right, beyond the rock.
- **Props and labels:** Orange rungs/railings sit at the trail edge, with a red "DEATH · FALL" warning label and skull icons (one near the centre-right, one at lower right). White spiky stalactite-like shapes line the far top edge. Small yellow arrows appear on the left wall and near the top centre.
- **Figures:** Only the player marker.

**What looks wrong against the request:**
- The chasm is not a permanent side of the trail. On the right, a solid rock mass blocks the view into the drop, so the chasm shows only through gaps. It should be an open drop along one side the whole length of the trail, as the request says.
- The trail reads as a cave corridor, enclosed by walls on its left and right, rather than a ledge along an edge.

**Also seen:**
- A grey floating slab sits at the far lower-left.
- The dark rock mass on the right appears to overlap and clip the trail edge.
- Orange railing segments float beside the path, not tied to any edge.

**Likely target:** Chasm Trail, map id 60842 (the only captured room). I am fairly sure, since it is the viewed and current room. The problem is most likely the right-hand rock mass and the bank wall, not the room's exits. The exact fault is a guess from the picture alone.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Chasm trail rooms such as 60842 keep an open chasm side along the ledge rather than closing the chasm behind a cave wall with occasional windows.
- Capture rooms: 60842

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1470.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Root cause (2026-12-19)

Covered by FIX.639 (the cave shell walls the Chasm Trail off from the shaft; open only at the FALL exits). Fix it there, not per room; this map edit closes when FIX.639's pictures of 60842 pass. No hand line written.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1470/8453e7db0051e278627609fff6c6f2b2d0ac29c620f7c98ebc7e674a2b6ddec6-2026-12-24-60842-player.png
- <keep>/finds/after-pictures/MAPEDIT.1470/dbcd6b2e31f39e39e945bcd60d48d5112b2b64f0d519bfcfa2f8a75006cf9eb8-2026-12-24-60842-down.png
- <keep>/finds/after-pictures/MAPEDIT.1470/ca076665f5853e1064dd8058cb1c3aacfc4f2575852192b7e6258ba8986ecbf7-2026-12-24-60842-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

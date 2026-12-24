---
id: "MAPEDIT.1422"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "571bef7db18ad171298629862ed5a1ab"
requested_at: "2026-12-10T21:44:30Z"
follows: "MAPEDIT.1009"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
visual_proof: {"landed": "65489570f3c4 2026-12-22", "scope": "d7f378fa94794b5f3ba5f7faca9a4236dff517677795dffdc29b5e3bfcea55c4", "cameras": ["200|517.8:33.78:180.91:32.1:36.4"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1422/2026-12-24-200-player.png", "<keep>/finds/after-pictures/MAPEDIT.1422/2026-12-24-200-play-south.png", "<keep>/finds/after-pictures/MAPEDIT.1422/2026-12-24-200-side-south.png", "<keep>/finds/after-pictures/MAPEDIT.1422/2026-12-24-200-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1422/2026-12-24-200-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: a large raised grey hill now fills the south side of 200 and a wide cave mouth with stone jambs and lintel and a dark opening is set in its south face under the hill, labelled scree (200-side-south, 200-play-south, 200-close, 200-overview); the south side is no longer bare flat ground with a floating label."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1422 — the cave to the south may be much more impressive - there is a whole room for that on the map . rais

## Request and captured context

```json
{
  "context": {
    "current_room": "200",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "200"
  },
  "created_at": "2026-12-10T21:44:30Z",
  "description": "the cave to the south may be much more impressive - there is a whole room for that on the map . raise a hill add the entrance",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "419218d35e67ee387e2903aa1eeb2d5be1caab6a0ca003e8812b80b002070928",
    "source": "map"
  },
  "picture": {
    "bytes": 115262,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 32.1,
      "looking_down_degrees": 36.4,
      "position": [
        517.8,
        33.78,
        180.91
      ]
    },
    "format": "webp",
    "height": 969,
    "width": 1599
  },
  "request_id": "571bef7db18ad171298629862ed5a1ab",
  "rooms": [
    {
      "authored": {
        "centre": [
          60,
          -44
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
          60,
          -44,
          0.192977234721184
        ]
      },
      "key": "mume:6471048",
      "map_id": "200",
      "mmapper_cell": [
        60,
        -44,
        0
      ],
      "name": "Worn Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-10T21:44:37.892Z"
  }
}
```

## What the picture shows

**1. View:** The camera is high (height about 34) and looks down at about 36° from horizontal. It faces roughly north-northeast (heading 32°), so the top of the picture is further north and the bottom is toward the south-southwest. The viewed room is Worn Trail (map id 200), which is the room the camera is aimed at. The player marker is a small figure with a cyan ring near the centre-left of the frame.

**2. What is drawn:**
- **Ground:** Pale sandy-grey earth covers most of the frame. A dark dirt track curves from the lower centre toward the bottom edge, following the trail name. Dark green grass fills the far top and top-right corners.
- **Ridge and rocks:** A long, continuous ridge of grey and brown boulders runs across the top of the view, with a bright rounded peak near top-centre-right.
- **Props:** Olive-green shrubs and dark round bushes are scattered across the middle and right. A grey-brown rock stands on the left, and a rock cluster with bushes sits at the bottom centre.
- **Labels:** The word "scree" appears in a small label near the centre-right, beside a small dark stone.
- **Dotted patches:** Stippled, hatched ground patches sit on the mid-left and centre.
- **Water:** A dark green-blue area is visible at the bottom-left corner.

**3. What looks wrong against the request:**
- The request asks for a hill to be raised to the south with a cave entrance. The area south of the viewed room (the bottom of the picture) is flat ground with bushes and a rock cluster. No hill and no cave opening is visible there.
- A grey, slab-like rock outcrop sits at the lower centre-left, near the track. It is the closest thing to an entrance, but it is a plain rock, not an opening.
- **Also seen:** The stippled hatch patches look like unfinished or overlay texture. The "scree" label floats in open ground without a clear object beneath it.

**4. Likely target:** Worn Trail, map id 200, and the ground south of it along the track. I am fairly confident about the room, since it is the viewed room and the track matches the name. The exact spot for the hill and entrance is a guess, most likely the grey outcrop near the bottom-centre.

_Read at intake on 2026-12-10 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1422.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1422/2026-12-24-200-player.png
- <keep>/finds/after-pictures/MAPEDIT.1422/2026-12-24-200-play-south.png
- <keep>/finds/after-pictures/MAPEDIT.1422/2026-12-24-200-side-south.png
- <keep>/finds/after-pictures/MAPEDIT.1422/2026-12-24-200-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1422/2026-12-24-200-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

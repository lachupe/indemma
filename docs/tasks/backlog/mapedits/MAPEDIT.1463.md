---
id: "MAPEDIT.1463"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4e809dcd696de2668e9852f63ef67522"
requested_at: "2026-12-17T21:27:22Z"
verification: {"visual": "Second hill layer removed at 5705 and north icon/room aligned"}
topic_plan: "self"
fast_check: "place_by_hand.py check + test_specs_apply"
deep_check: "quick_gate --landing + bake + visual check"
implementers: ["agy-ca702afd"]
landed: "68715f704e61 2026-12-20"
visual_proof: {"landed": "68715f704e61 2026-12-20", "scope": "21ccd2fd70129cb3f37461508960027f2e8b0436c0c9d9a36a7b978dbac3eea9", "cameras": ["5705|4833.06:19.75:658.97:294.1:8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1463/51e8b010d2ea4bcbda206fc455a07b1216430a2ebedc0b71d5091b1a96e845f0-2026-12-24-5705-player.png", "<keep>/finds/after-pictures/MAPEDIT.1463/491f0076d6bdcf2186624c63c212fcf447cfd9634e223b9407e2625a7a39dad4-2026-12-24-5705-side-north.png", "<keep>/finds/after-pictures/MAPEDIT.1463/ccf6180982d51e01235c82e99ecc06222b0b720208c22f570d5732dfff5e6f18-2026-12-24-5705-overview.png"], "condition": "Second hill layer removed at 5705 and north icon/room aligned", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: both asks hold \u2014 the tall second stone tier of the hill above the cave is removed and the north icon/room is raised level with room 5705 (5705-player.png, 5705-side-north.png, 5705-overview.png)."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1463 — This whole second layer of the hill is NOT needed. THe icon to the north and room to the north shoul

## Request and captured context

```json
{
  "context": {
    "current_room": "5705",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5705"
  },
  "created_at": "2026-12-17T21:27:22Z",
  "description": "This whole second layer of the hill is NOT needed. THe icon to the north and room to the north should be AS HIGH",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 164442,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 294.1,
      "looking_down_degrees": 8,
      "position": [
        4833.06,
        19.75,
        658.97
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "4e809dcd696de2668e9852f63ef67522",
  "rooms": [
    {
      "authored": {
        "centre": [
          325,
          -75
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
          325,
          -75,
          2.5
        ]
      },
      "key": "mume:8937068",
      "map_id": "5705",
      "mmapper_cell": [
        325,
        -75,
        0
      ],
      "name": "Among the Ruins"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T21:27:28.077Z"
  }
}
```

## What the picture shows

**View**
The camera stands high above the hill, about 17 units above the viewed room, looking west-northwest (heading 294°) and tilted down 8°. The viewed room is 5705 "Among the Ruins", and the player is probably in or near it.

**What is drawn**
- **Ground:** green grass covers the foreground and the hill. Sand and tan earth lie farther back, with grey rock outcrops and distant hills.
- **Ruins (centre):** a tall, layered stone structure, mostly tan and brown. A raised upper wall runs across the top of the hill from left to right, with a second, lower stone tier and blocky steps below it.
- **Entrance (right of centre):** a dark arched tunnel or doorway set into the rock, with a faded label that reads roughly "...ossydoor" floating above it.
- **Marker (centre-top):** a small dark figure with a cyan base ring stands on the grass above the ruins. This is probably the player or the room icon.
- **Props:** scattered trees (pine and broadleaf), boulders, a small round tower at the upper right, and a wooden fence near the centre.
- **Distant labels:** "Bree", "Fornost" and "The Blue Mountains" are landmarks far away, not room labels.

**What looks wrong against the request**
- **Upper stone tier:** the request says this second layer is not needed. In the picture it is the high wall block across the top of the hill, from roughly the left-centre to the right-centre.
- **Icon and north room height:** the icon at centre-top sits on a grassy ledge, and the room behind it appears at a different height from the ruin tier. The request says both should be the same height. The picture does not show the north room clearly enough to confirm its level.

**Also seen**
- A tall grey block at the lower right of the ruins looks like a floating or misplaced slab.
- Stone walls appear to overlap at the join between the upper and lower tiers.

**Likely target**
- **Room 5705 "Among the Ruins":** most likely the subject, since it is the viewed room and the context gives it as the only captured room. Confidence is moderate.
- **The room to the north:** not in the captured context, so I cannot give its name or id.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Second hill layer removed at 5705 and north icon/room levelled via place_by_hand.py.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1463.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1349 (A house's opening is levelled to its room's own floor, not to the ground room it stands on), and this ticket waits for it.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1463/51e8b010d2ea4bcbda206fc455a07b1216430a2ebedc0b71d5091b1a96e845f0-2026-12-24-5705-player.png
- <keep>/finds/after-pictures/MAPEDIT.1463/491f0076d6bdcf2186624c63c212fcf447cfd9634e223b9407e2625a7a39dad4-2026-12-24-5705-side-north.png
- <keep>/finds/after-pictures/MAPEDIT.1463/ccf6180982d51e01235c82e99ecc06222b0b720208c22f570d5732dfff5e6f18-2026-12-24-5705-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

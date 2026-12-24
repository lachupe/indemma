---
id: "MAPEDIT.1267"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e03133b3958351c8ec5d4d4d5da15961"
requested_at: "2026-11-28T00:35:17Z"
landed: "0b5f16233bb8 2026-12-19"
visual_proof: {"landed": "0b5f16233bb8 2026-12-19", "scope": "e5398b301ece702ab78f4f57a41495f138ce16d7cd04b9dd3786f60a8764d9e7", "cameras": ["119278|5507.2:-1.18:1572.16:67:14.3"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1267/2026-12-24-119278-player.png", "<keep>/finds/after-pictures/MAPEDIT.1267/2026-12-24-119278-play-north.png", "<keep>/finds/after-pictures/MAPEDIT.1267/2026-12-24-119278-play-south.png", "<keep>/finds/after-pictures/MAPEDIT.1267/2026-12-24-119278-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1267/2026-12-24-119278-close.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the plain chair of the request picture is gone; a carved stone seat stands by the patterned rug (119278-player)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session during the rounds; applied to the last round's passes under the same instruction", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1267 — this is not a chrone, this is a chair!

## Request and captured context

```json
{
  "context": {
    "current_room": "119278",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119278"
  },
  "created_at": "2026-11-28T00:35:17Z",
  "description": "this is not a chrone, this is a chair!",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 81264,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 67,
      "looking_down_degrees": 14.3,
      "position": [
        5507.2,
        -1.18,
        1572.16
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "e03133b3958351c8ec5d4d4d5da15961",
  "rooms": [
    {
      "authored": {
        "centre": [
          371,
          -133
        ],
        "frame": "space:the-troll-caves",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-troll-caves",
        "position": [
          371,
          -133,
          -1
        ]
      },
      "key": "mume:303962",
      "map_id": "119278",
      "mmapper_cell": [
        374,
        -133,
        0
      ],
      "name": "Chieftain's Throneroom"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:35:24.178Z"
  }
}
```

## What the picture shows

**View:** The camera stands south-west of the room's centre and looks north-east (heading 67°, about east-north-east), tilted down about 14°. The viewed and current room is Chieftain's Throneroom (map id 119278). The player stands near the centre-left of the view, marked by a cyan ring on the ground.

**What is drawn:**
- **Ground:** Rough, cracked, dark brown-grey rock floor across the whole view, lit dimly.
- **Walls:** A tall cave wall of brown rock fills the far side, with a dark ceiling or overhang above it. The sky-like top band is near-black.
- **Pillars:** Two dark, thick columns stand in the foreground, one at left and one at right, each on a lumpy rock base. A thinner column stands in the distance at the top centre.
- **Platform:** A flat, raised, orange-brown square slab lies on the floor just right of the player, with a rim of about a step's height.
- **Far-right prop:** Against the far wall, right of the slab, is a stacked object: two wooden blocks on a thin upright post. It reads as a crude chair or stool with a back post, not a throne-like seat.
- **Figure:** The player stands on the floor, a small figure with reddish hair in a dark coat.
- **Labels:** Yellow letters are drawn in the 3D view: "A" at left, "S" near the bottom, "D" at right, and a faint mark by the player's feet. These look like direction key hints.

**What looks wrong against the request:** The request says the object is a chair, not a throne ("chrone"). The stacked wooden prop on the far wall, right of the slab, is the piece in question. Its drawn shape is a block-and-post form, which matches the chair description. If the map names it a throne, the name should be changed to chair.

**Also seen:** The slab's rim and the pillar bases are blocky; the far column has a pale patch. None of these are clear gaps or floating pieces.

**Likely target:** The stacked prop in Chieftain's Throneroom (119278). I am fairly sure (about 70%) that it is the object the request refers to. The room's name itself and the chair-like shape both point to it, but the picture cannot show the map label, so this is a guess.

_Read at intake on 2026-11-28 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still same fucking chair

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1267.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Model plan (2026-12-11)

- Thing: `prop:goblin-chieftain-throne`
- Classification: NEW
- Place: map room 119278 Chieftain's Throneroom (the Ancient Broken Road)
- Culture: orcish (goblin chieftain, Ancient Broken Road)
- Tone: grim, crude-grand, smoky
- Existing models checked: assets.py find throne, high seat, dais, goblin, chieftain: only dwarven thrones (bm-obsidian-throne, bm-ebony-high-seat, moria_graven_throne); FIX.797 step 6 gives the kind throne a throne piece; not checked in keep/
- Verdict: No orcish throne is installed. New row written; the chair-as-throne spec leaves in FIX.797.
- Importance: P2

Waits on model: prop:goblin-chieftain-throne

Waits on model: prop:wooden-throne (FIX.797 slice 6b: the default throne draws it; the chair stays until it is installed)

## Acceptance 2026-12-17: broken

The user's words (tools/accept.py, 2026-12-17-2241.json):

> Still, exactly the same chair. Delete this chair from the models

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1369 (An iron throne lies unused, and every throne with no named look is a chair).

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1267/2026-12-24-119278-player.png
- <keep>/finds/after-pictures/MAPEDIT.1267/2026-12-24-119278-play-north.png
- <keep>/finds/after-pictures/MAPEDIT.1267/2026-12-24-119278-play-south.png
- <keep>/finds/after-pictures/MAPEDIT.1267/2026-12-24-119278-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1267/2026-12-24-119278-close.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session during the rounds; applied to the last round's passes under the same instruction. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

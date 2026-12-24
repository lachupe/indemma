---
id: "MAPEDIT.1462"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2507086cdf07e540830a4d3802cb7f88"
requested_at: "2026-12-17T21:26:44Z"
follows: "MAPEDIT.1427"
verification: {"visual": "Roofs at 5704 match building style instead of generic normal house roofs"}
topic_plan: "self"
fast_check: "Focused roof-style rule smoke test"
deep_check: "quick_gate --landing + visual check"
implementers: ["agy-ca702afd"]
landed: "5f8d848e743f 2026-12-20"
visual_proof: {"landed": "5f8d848e743f 2026-12-20", "scope": "9b1be64eab71fd3466fc3fe432999e6a96b11b3c1227d80192b9fe4abf75525c", "cameras": ["5704|4913.15:57.02:613.61:324.8:33.5"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1462/f60630cc0e0e772b565bc3ca7bfc9c1d8a9c594a7627182799f82ddc22f8ec4b-2026-12-24-5704-player.png", "<keep>/finds/after-pictures/MAPEDIT.1462/13e1865e86a50b0f5670b42cf85ca5c2f3ecc3417d57cf0e52d6ff742e30a573-2026-12-24-5704-overview.png"], "condition": "Roofs at 5704 match building style instead of generic normal house roofs", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the long plain brown pitched house roofs of the request are gone \u2014 5704-player.png shows the temple under one flat grey cross-shaped roof with two round brown domes, and 5704-overview.png shows the same cross-shaped flat roof with the two domes, matching the domed temple and not normal house roofs."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1462 — Roofs are still the same as normal houses use

## Request and captured context

```json
{
  "context": {
    "current_room": "5704",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5704"
  },
  "created_at": "2026-12-17T21:26:44Z",
  "description": "Roofs are still the same as normal houses use",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 27394,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 324.8,
      "looking_down_degrees": 33.5,
      "position": [
        4913.15,
        57.02,
        613.61
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "2507086cdf07e540830a4d3802cb7f88",
  "rooms": [
    {
      "authored": {
        "centre": [
          330,
          -69
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          0.75,
          0.75
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          330,
          -69,
          0
        ]
      },
      "key": "mume:9229105",
      "map_id": "5704",
      "mmapper_cell": [
        325,
        -74,
        0
      ],
      "name": "The Entrance Hall of the Temple"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-17T21:26:51.047Z"
  }
}
```

## What the picture shows

**View:** The camera stands high and far south-east of the scene, looking north-west (heading 324.8°, north is up on the map). It looks down at about 33.5°, with a 40° field of view. The viewed room is 5704, The Entrance Hall of the Temple, which is the small walled courtyard at the bottom centre of the picture.

**What is drawn:**
- **Viewed room (centre-bottom):** A low square enclosure with a sandy, tan floor and brownish stone walls about waist-high. A small dark figure stands near the middle. A dark opening sits in the south-east wall, and a block or post stands at the north-west corner.
- **North-east of the hall (right and behind):** Two long buildings with long, pitched, flat brown roofs, meeting along a ridge. Their walls are brownish stone with dark trim, and the roofs look like plain sloped slabs.
- **Over the hall:** A smaller hipped roof of the same brown sits over the hall's north-east side and overlaps the long roofs.
- **South-west and west (left):** A large flat, dark blue-grey area, probably water, with a stepped edge. A rocky outcrop sits at the far left.
- **Far north-west (top-left):** Hazy fields with fences and trees, faded by fog.
- **Ground:** Flat olive-grey around the buildings.

**What looks wrong against the request:**
- The request says the roofs should match normal house roofs. The roofs here are flat, uniformly brown, untextured sloped planes, with no visible tiles, thatch or other detail. Whether they differ from normal houses cannot be judged from the picture alone (guess: they are the wrong material or texture).
- The hipped roof over the hall overlaps the long roofs, so the two roof pieces appear to intersect.

**Also seen:**
- A dark flat shadow or slab sits at the left edge of the long building near the water, around the upper-left of the buildings.

**Likely target:** Room 5704 (The Entrance Hall of the Temple) is the most likely subject, since the request concerns its roof and it is the only captured room. Confidence is moderate, because the picture does not show whether the request means the hipped roof over the hall or the long roofs beside it.

_Read at intake on 2026-12-17 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Roofs at 5704 match the building style instead of generic normal house roofs.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1462.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1462/f60630cc0e0e772b565bc3ca7bfc9c1d8a9c594a7627182799f82ddc22f8ec4b-2026-12-24-5704-player.png
- <keep>/finds/after-pictures/MAPEDIT.1462/13e1865e86a50b0f5670b42cf85ca5c2f3ecc3417d57cf0e52d6ff742e30a573-2026-12-24-5704-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

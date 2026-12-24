---
id: "MAPEDIT.1512"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d66513353bcef3c93f13f76d96bf2e62"
requested_at: "2026-12-19T23:52:41Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare deck endpoints with 11531 and 11523."
deep_check: "Revisit 11530 at the reported camera and from adjacent rooms after exit and return. Both ends of the bridge meet the approaches without a vertical gap."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House kit"]
landed: "cc159cf77cc9 2026-12-22"
user_word: {"quote": "close", "day": "2026-12-24", "source": "the verification session: the user's answer to whether to close the 15 passes the tool refused", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1512 — The bridge does not connect N and S sides, it is below

## Request and captured context

```json
{
  "context": {
    "current_room": "11530",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11530"
  },
  "created_at": "2026-12-19T23:52:41Z",
  "description": "The bridge does not connect N and S sides, it is below",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 188280,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 87.2,
      "looking_down_degrees": 21,
      "position": [
        2941.37,
        20.12,
        2517.44
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "d66513353bcef3c93f13f76d96bf2e62",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -192
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213,
          -192,
          0
        ]
      },
      "key": "mume:1529262",
      "map_id": "11530",
      "mmapper_cell": [
        213,
        -192,
        0
      ],
      "name": "On the Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:52:47.050Z"
  }
}
```

## What the picture shows

**View:** The camera stands east-southeast of the bridge and looks roughly east (heading 87°, a little north of due east), tilted down about 21°, at about 20 units above ground. The viewed room is "On the Bridge" (map id 11530), and the player's figure stands on the bridge deck near the middle of the picture.

**What is drawn:**
- **Canal:** A blue-green water channel runs from the far side of the image toward the viewer. Its banks are pale stone walkways with rounded boulders and grass at the water's edge.
- **Bridge:** A pale stone arched bridge crosses the canal left to right, so its ends lie on the north and south banks. The deck is at roughly ground-level height, and the arch opens beneath it.
- **Under the bridge:** A wooden plank platform sits in the water under the arch. A cyan down-anchor marker hangs over it.
- **Mid-canal platform:** A second wooden plank platform floats in the water further from the camera, with a cyan up-arrow marker.
- **Labels:** "Under the Bridge, 1 storey down" appears twice, once above the mid-canal platform and once drawn across the bridge deck. "> crack" appears on the left (north) bank.
- **Buildings:** Grey-roofed white-walled houses surround the canal, with a walled plaza and a green-water pool to the right (south).

**What looks wrong against the request:**
- The bridge deck itself is the spot labelled "Under the Bridge, 1 storey down". That suggests the under-bridge room sits at the deck's height rather than below it. The request says the bridge should be below, so the lower room's placement looks wrong (guess).
- The bridge's own room, "On the Bridge", appears to be at ground level, the same height as the banks. Its N/S connection looks plausible, so the wrong element is probably the lower room's height.

**Also seen:** The mid-canal up-arrow and under-arch down-anchor markers are exit indicators, and the two platforms are floating above the water surface. The "crack" label is a loose label on the west bank.

**Likely target:** The "On the Bridge" room (11530), with the "Under the Bridge" room near it. I am fairly sure the bridge is involved, but the under-bridge room's map id is not in the context, so I cannot name it.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- Both ends of the bridge meet the approaches without a vertical gap.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1512.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. The taller stone vault extends 1.25 m over each road. Recheck both ends and walk the crown above the river. Keep individual visual acceptance pending.

## Note 2026-12-21

Checked actual stone deck mesh in Godot. North and south both reach 1.25 m into their approaches, 0.012 m below street at each end. The deck walk in both directions passed. 39 checks across both bridges. See storage/topics/feat-633/review-43/bridge_height-run.txt. Await visual verification.

## Closed by the user, 2026-12-24

> close

Source: the verification session: the user's answer to whether to close the 15 passes the tool refused. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

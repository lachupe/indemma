---
id: "MAPEDIT.1514"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6efa587bba88e059ab97d941785d2c2e"
requested_at: "2026-12-19T23:53:48Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare deck depth and landing geometry with all connected ways."
deep_check: "Revisit 11526 at the reported camera and from adjacent rooms after exit and return. The bridge fits its span and shows a usable way east to 11573."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House kit"]
landed: "cc159cf77cc9 2026-12-22"
visual_proof: {"landed": "cc159cf77cc9 2026-12-22", "scope": "f4d8bf02d16997978402676c30975418c3f7ca6b8810e8aba74f4c7a86fd12ef", "cameras": ["11526|3039.38:41.64:2545.64:1:49"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1514/162aed1702292881d5e2b0bc17f13721cacb3cac2ff58ce1056b9c44a7fdf62d-2026-12-24-11526-player.png", "<keep>/finds/after-pictures/MAPEDIT.1514/eae7d0d18ecdd10598d5c44ff3384357d2f6f3af7ca355a69b71a687d19c97c4-2026-12-24-11526-side-east.png", "<keep>/finds/after-pictures/MAPEDIT.1514/d04623cbdea6f7a42ad118a5177c0df114d6e469a53ba3bdf378af8c1ff7ffe9-2026-12-24-11526-overview.png"], "condition": "Check every requested change in the reported room and inspect the whole room", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "both asks: the ragged dark timber walk is replaced by a clean, wide light-timber bridge that fits between the buildings (11526-player, 11526-overview), and the east exit is now manifested as a timber landing branching off the bridge's east side onto the stone quay, with the east approach shown in 11526-side-east"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1514 — This bridge does not really fit. There iis exit east as well - it is not manifested at all

## Request and captured context

```json
{
  "context": {
    "current_room": "11526",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11526"
  },
  "created_at": "2026-12-19T23:53:48Z",
  "description": "This bridge does not really fit. There iis exit east as well - it is not manifested at all",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 215298,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 1,
      "looking_down_degrees": 49,
      "position": [
        3039.38,
        41.64,
        2545.64
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "6efa587bba88e059ab97d941785d2c2e",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -191.5
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          2
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          216,
          -192,
          0
        ]
      },
      "key": "mume:1395213",
      "map_id": "11526",
      "mmapper_cell": [
        216,
        -192,
        0
      ],
      "name": "A Small Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:53:54.575Z"
  }
}
```

## What the picture shows

**View:** The camera looks almost straight north (heading 1°), tilted 49° down from a height of about 42. The viewed room is 11526, "A Small Bridge", which is the narrow plank bridge running north-south across the centre of the picture.

**What is drawn (relative to the viewed room):**
- **North:** The bridge ends at a grey flagstone road with white stone parapet walls on both sides. Beyond it are roofed buildings and a small paved yard.
- **South:** The bridge ends at a second flagstone road. Below it, a stone building with a brown roof sits on the west bank, and another roofed building sits at bottom right.
- **West:** Teal water runs alongside the bridge. Beyond it is a large brown-tiled roof on a white stone building.
- **East:** Teal water lies directly beside the bridge, about 130 px wide. Beyond the water is a paved stone quay with a pale wall and a brown roof to the north-east.
- **Bridge itself:** Weathered grey planks, some warped, broken and gapped. Small dark props or debris sit on it, and a cyan-ringed object is near the middle. A dark figure or barrel stands near the north end on the stone road.
- **Water:** Teal, with rocky shoreline at the far left and right edges.

**What looks wrong against the request:**
- The request says there is an east exit that is not shown. The bridge has no plank, walkway, or stub reaching east across the water to the quay. The east side is open water, so the east exit is missing.
- The bridge's plank strip looks narrow and fragmented against the wider stone roads it joins at north and south.

**Also seen:** Broken or floating plank fragments along the bridge; overlapping roofs where the large west building's roof covers the bank edge; grey-toned stone slabs on the north-east corner.

**Likely target:** Room 11526 "A Small Bridge", high confidence. The missing east connection is the piece to add, most likely between the bridge's middle and the east quay (the request does not specify which way it should be built beyond "east").

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The bridge fits its span and shows a usable way east to 11573.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1514.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Bridge provenance check

The House Kit proposal 5a16156244 fits a 5.02 m boardwalk with an east landing. Offline kit-boardtrip passed all 13 checks. Preview <storage>/kit-remains-shots/river.png. Preflight found the hand-chosen br1219_plank_rotten would be replaced. ADR 0332 choice requested before releasing.

## Bridge replacement approved

User decision, 2026-12-21 (ADR 0332): “Yes, replace the old Tharbad bridge with the new timber walk and east landing. Resume the bake and land everything. Keep the coordinator stopped.”

## Timber walk landed

Approved timber walk with east landing in 3695962465. Original br1219_plank_rotten retained in model_swapped_out with the user decision. Earlier kit-boardtrip 13/13. Capture set kit-win2200-joint.

## Outcome pending visual review, 2026-12-21

The approved replacement and east landing are on main 3695962465 via 31244c7133. Previous 5.02 m timber walk passed 13 offline checks in kit-boardtrip.log. Confirm the actual release in both directions and on the east approach.

## Note 2026-12-21

Checked actual timber deck and east arm. North and south end 0.010 m below approach. East arm reaches 0.25 m into 11573 with 0.015 m height difference. All three are centred on the exit lines. See storage/topics/feat-633/review-43/bridge_height-run.txt. Visual check remains.

## Note 2026-12-22

Cause found 2026-12-22, storage topics/feat-633/review-43/claude-1221/partial-reports.md. The dots on the east arm are 8 mm gaps between boards; the deck is a flat colour. Being fixed on fix/partial-reports-1222.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1514/162aed1702292881d5e2b0bc17f13721cacb3cac2ff58ce1056b9c44a7fdf62d-2026-12-24-11526-player.png
- <keep>/finds/after-pictures/MAPEDIT.1514/eae7d0d18ecdd10598d5c44ff3384357d2f6f3af7ca355a69b71a687d19c97c4-2026-12-24-11526-side-east.png
- <keep>/finds/after-pictures/MAPEDIT.1514/d04623cbdea6f7a42ad118a5177c0df114d6e469a53ba3bdf378af8c1ff7ffe9-2026-12-24-11526-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

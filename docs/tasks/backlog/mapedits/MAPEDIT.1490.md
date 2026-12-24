---
id: "MAPEDIT.1490"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3a679c047ed6a23bdc6e6405307d6832"
requested_at: "2026-12-19T23:38:06Z"
topic_plan: "docs/plan/house-kit-track.md"
verification: {"visual": "From 117075 show the bend between house fronts widening south and the narrow alley west. Check the actual facade gap along 117075 to 117077 and all four ways at the bend."}
fast_check: "Compare wall and door positions with the six-yard and three-yard readings. A paving width alone cannot prove facade separation."
deep_check: "Walk 117077 south through 117076 into the bend. Turn west into 117620, return and check the eastern shop. Keep all real doors and the carriageway clear."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
landed: "0eb04b4b83e5 2026-12-23"
visual_proof: {"landed": "0eb04b4b83e5 2026-12-23", "scope": "9931ce736ce26a9190c2cabbec69a6f6381608d86a59473a04984f8deca1987b", "cameras": ["117075|3502.17:51.18:1316.57:347.8:36.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1490/4459a3c8f4a6c02182acd1c14a2e6cc9d7a1699f5c41427f91535c94ee7bd1bc-2026-12-24-117075-player.png", "<keep>/finds/after-pictures/MAPEDIT.1490/4f81a957b8f6d1d978730d8bf37cd64e5e3db95f7c8e68bc126e86f55fe5cd71-2026-12-24-117075-overview.png"], "condition": "From 117075 show the bend between house fronts widening south and the narrow alley west. Check the actual facade gap along 117075 to 117077 and all four ways at the bend.", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: in 117075-player the street at the player is now a narrow lane between the house fronts (dark-timbered house west, the blue half-timbered house shown cut away east), where the request showed a wide open sandy road; 117075-overview shows the same tight gap and the bend between the house rows."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# MAPEDIT.1490 — I was promised narrow street, like in the POC

## Request and captured context

```json
{
  "context": {
    "current_room": "117075",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117075"
  },
  "created_at": "2026-12-19T23:38:06Z",
  "description": "I was promised narrow street, like in the POC",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 185260,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 347.8,
      "looking_down_degrees": 36.8,
      "position": [
        3502.17,
        51.18,
        1316.57
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "3a679c047ed6a23bdc6e6405307d6832",
  "rooms": [
    {
      "authored": {
        "centre": [
          244,
          -113
        ],
        "frame": "space:bree",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:bree",
        "position": [
          244,
          -113,
          0.0869565233588219
        ]
      },
      "key": "mume:10599315",
      "map_id": "117075",
      "mmapper_cell": [
        244,
        -113,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:38:12.552Z"
  }
}
```

## What the picture shows

**View:** The camera stands high and to the south, looking north-northwest (heading 347.8°, nearly north) and tilted down about 37°. It looks down onto the village centre. The viewed room is Old East Road (117075), roughly at the middle of the picture.

**What is drawn:**
- **Ground:** A wide, pale sand-coloured open road runs north-south through the centre, with darker wheel-rut tracks on it. A second, dirt-brown road runs east-west along the bottom right. Grey cobbles cover the left (west) and upper-left areas. Green grass lies to the right (east) and top right, with a low hedge in the upper right.
- **Central road-side:** A translucent, pale-blue glassy block with a pyramid-like roof stands on the east side of the north-south road, in the middle of the picture.
- **Buildings:** Thatched, timber-frame houses on both sides. A long blue-and-brown half-timbered building runs along the top. A yellow and white house stands on the west side of the road, and a dark timber house with a chimney is in the lower left.
- **Props and figures:** A fountain at the top centre, lamp posts, a small figure on the road in the centre, a figure with a cart or animal at lower centre, and a stone-based tower house with a red door on the far right.
- **Labels:** None are visible.

**What looks wrong against the request:**
- The request asks for a *narrow street*. The north-south road here is wide, several room widths across, with open sand on both sides. Nothing in the picture shows the narrow street promised, so this is the likely complaint. The request does not say which part to narrow.
- The translucent blue pyramid-roofed block sits on the road edge and looks like a ghost or overlay volume, not a finished building. It may be a placeholder or a marker.

**Also seen:** Grey slab edges appear at the base of several buildings and along the grass boundary. The lower-left house and brown roofed structure overlap the frame edge, and the pale, flat road surface shows no walls to close it in.

**Likely target:** Old East Road (117075, mume:10599315), the viewed and current room. I am fairly confident (around 70%) because the picture centres on it and the road is what the request concerns. Adjacent rooms may also be involved, which I cannot confirm from the picture.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The street reads as a narrow Bree frontage consistent with the accepted lab reference while every real way and the usable carriageway remain clear.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype, pending review. The installed street uses a 16 m cell between unit plots. The lab narrow fixture is 2.3 m. The trade reach calls for about 2.7 m widening to about 5.5 m at this bend. See <storage>/bree-soil1/street.png. No walls moved. A change must reserve the lane and move entrances, walls, floors and upper supports together.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1490.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Combined package checks

House Kit 66c72127c3 in win2200-1220. On the shipped map, the Forward+ probe house-streets4 passed all 50 checks, including all 17 minimum paving widths and three chest-height readings on each of eight surveyed fronts. The probe counts instanced panes. Use a rendering device for --streets since dummy headless runs miss centre panes. Visual acceptance on the new world remains pending.

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype 12e1e5c7a3 fits sealed frontages on closed sides. Compare the 17 surveyed streets and verify doors and clear paths. Keep individual visual acceptance pending.

## Note 2026-12-21

Prototype 69338af90e uses the between-house measure including curbs. Offline mesh samples across opposite fronts gave 2.66–2.70, 4.04–4.07 and 5.43–5.46 m on 117077, 117076 and 117075. Mid-crossings stayed clear. Five side routes traversed both ways. All 17 paving gaps matched. Visual comparison pending. See storage/topics/feat-633/review-43/offline.log.

## Note 2026-12-21

All 17 profiled streets exercised on continuous return routes (81 checks including courtyard and under-bridge). Old East Road paired wall samples from north to south measure 2.66–2.70, 4.04–4.07, 5.43–5.46 m. The 117075 bend to west and east passed. See storage/topics/feat-633/review-43/street-results.md. Visual pairs pending release clearance.

## Note 2026-12-21

Prototype 90af8efe5c8c. New street probe passed 393 checks across all 17 profiles including dry centre samples, physical opening intervals, multi-height clearance and paired distances where present. Continuous walking passed separately. Visual checks still pending.

## Note 2026-12-21

21 Dec user flagged sparse pedestrian walks and central lamps in Tharbad. kit-deck-shots predates pavement and post fixes. Later kit-win2200-joint/street still shows broad plain paving at 11527. StreetDressing excludes decks and embankments, drops open edges, and moves only automatic approach lamps. Inspect pavement continuity and actual lamp positions on both sides before claiming parity. Prepared streets.views in storage/topics/feat-633/review-43.

## Note 2026-12-21

Pictures on main f8f05de054, 2026-12-21, original camera, read by the lead and by an independent reviewer. PART: verges narrow the lane, the fronts stand as far apart as before. The player asked for the narrow street of the POC. To goal 2 with Bree-hill.

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1490/4459a3c8f4a6c02182acd1c14a2e6cc9d7a1699f5c41427f91535c94ee7bd1bc-2026-12-24-117075-player.png
- <keep>/finds/after-pictures/MAPEDIT.1490/4f81a957b8f6d1d978730d8bf37cd64e5e3db95f7c8e68bc126e86f55fe5cd71-2026-12-24-117075-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.

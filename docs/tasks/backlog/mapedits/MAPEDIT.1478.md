---
id: "MAPEDIT.1478"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7c752f5b0e5fb8cd82fa685388f9cdcb"
requested_at: "2026-12-19T23:31:51Z"
verification: {"visual": "Compare 117094 with 117690 and 117691, then enter, leave and revisit. Check upper floors and the separate outer icon transform."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Measure wall bottoms, thresholds and eaves relative to the final floor for single and multi-room plans. Include a sloping street."
deep_check: "Compare 117094 with 117690 and 117691, then enter, leave and revisit. Check upper floors and the separate outer icon transform."
landed: "cc159cf77cc9 2026-12-22"
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["test_bree_crowns.py"], "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "cc159cf77cc9 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
implementers: ["House kit"]
asked_user: "2026-12-24 cc159cf77cc9 428adbbd3f457665 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1478 — The buildings, i guess are sinking in the terrain. I see roofs here

## Request and captured context

```json
{
  "context": {
    "current_room": "117094",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117094"
  },
  "created_at": "2026-12-19T23:31:51Z",
  "description": "The buildings, i guess are sinking in the terrain. I see roofs here",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 153614,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 9.8,
      "looking_down_degrees": 20.3,
      "position": [
        3380.24,
        19.72,
        1266.8
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "7c752f5b0e5fb8cd82fa685388f9cdcb",
  "rooms": [
    {
      "authored": {
        "centre": [
          238,
          -111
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
          238,
          -111,
          0
        ]
      },
      "key": "mume:6681408",
      "map_id": "117094",
      "mmapper_cell": [
        238,
        -111,
        0
      ],
      "name": "West Gate of Bree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:31:57.631Z"
  }
}
```

## What the picture shows

**1. View:** The camera stands high and behind the scene, looking north with a heading of about 10° (slightly east of north) and tilted down about 20°. The viewed room is 117094, West Gate of Bree. The player's position is not clear from the picture. The camera position (x 3380, z 1267) does not obviously match the room's display position (238, -111), so the link is uncertain.

**2. What is drawn:**
- **Ground:** Mostly green grass. Brown earth terraces with stepped edges cut across the left half. A sandy-beige yard lies centre and right, and grey cobblestones fill the right side.
- **Centre:** A dark wooden house with two windows and a dark roof. Its front is open toward a stone-coloured yard, and a figure stands near the doorway.
- **Walls:** A tan, block-like wall runs left to right across the middle and bottom-left. A wooden fence sits far left. A hedge runs along the middle and bottom.
- **Right:** A large yellow thatched building with a beige front and a brown door. Further right is a half-timbered blue-walled house.
- **Back:** Several thatched and grey-walled houses, with pointed roofs, sit along the rear. A small well stands on the cobbles at right.
- **Props and figures:** A small figure stands on the sand, a wooden signpost-like post stands at centre-right, and there are bushes and trees at far left.
- **Labels:** None visible.

**3. Against the request:** The request says buildings seem to sink and roofs show. In the picture, the cream-coloured pyramid roof at bottom centre-right has no visible walls beneath it. This suggests its walls lie below the ground. The large dark house and the thatched house at right look correctly grounded, so the sinking may be limited to a few buildings.

Also seen: a grey box-like slab at the dark house's doorway, which may be a crate or a stray block. The brown terrace steps look like floating or sunken ground pieces. The tan wall has a gap near the centre.

**4. Likely pieces:** The request most likely points at the cream-roofed building in the bottom foreground, or whatever building sits there, within room 117094's area. Confidence is low (about 40%), since only room 117094 was captured and its coordinates do not clearly match the camera.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- Street-facing ground floors, sills and doors stand above their own foundations. No roof meets the road or covers a live door. Preserve designed changes in grade.

### Investigation, 2026-12-20

West Gate 117094 shows a roof reaching the road. At 5e6605efd0 bree_crowns subtracts P.LEVEL (4.6 m), putting 117690 wall bottoms at −4.6 m. LocalSpaceRoot.fit_lid sets the roof origin to the room floor. Verify final transforms before changing either path.

See [House kit acceptance](../../../plan/house-kit-track.md#topic-acceptance).

## Processing and acceptance

Keep with the held Bree prototype for diagnosis. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1478.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Surveyed foundations and storey elevation. Compare the three West Gate plots after entry and return. Keep individual visual acceptance pending.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the West Gate houses' walls meeting the ground: 117094-player is taken from above with a thatched roof filling the right half and its eave reaching the grass at the bottom left, so whether that house's walls stand above the ground or sink cannot be read; 117094-overview is top-down and shows only roofs. The cream pyramid roof from the request no longer stands there.
Missing view: room 117094, street eye height, facing the thatched house south-east of the player and the dark house north, showing walls, doors and eaves down to the ground
Capture plan: e26b2d43870b363ac60ca260d1689718c7d32c0c93b548a3388fe1108192315b

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: test_bree_crowns.py
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

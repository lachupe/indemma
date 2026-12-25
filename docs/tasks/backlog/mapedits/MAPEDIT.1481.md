---
id: "MAPEDIT.1481"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c501bae4c3adc49a30ce51d1f9f36b17"
requested_at: "2026-12-19T23:33:24Z"
verification: {"visual": "Repeat the reported view at 117092 with a slow pan and zoom in both directions, then walk toward the West Gate and back."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check exposed wall and land intersections at the road edge and neighbouring elevation changes."
deep_check: "Repeat the reported view at 117092 with a slow pan and zoom in both directions, then walk toward the West Gate and back."
landed: "89cca6448a11 2026-12-22"
landed_work: "e545d9f8942c"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["structure_dial_smoke"], "remaining": "flicker can only be judged live", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "89cca6448a11 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 89cca6448a11 65f8c368c4303b3f the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1481 — There the house is flickering due to terrain conflicting with the house wall

## Request and captured context

```json
{
  "context": {
    "current_room": "117092",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117092"
  },
  "created_at": "2026-12-19T23:33:24Z",
  "description": "There the house is flickering due to terrain conflicting with the house wall",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 258490,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 19.7,
      "looking_down_degrees": 17.1,
      "position": [
        3412.52,
        9.32,
        1239.65
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "c501bae4c3adc49a30ce51d1f9f36b17",
  "rooms": [
    {
      "authored": {
        "centre": [
          240,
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
          240,
          -111,
          0.217391297221184
        ]
      },
      "key": "mume:6234266",
      "map_id": "117092",
      "mmapper_cell": [
        240,
        -111,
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
    "received_at": "2026-12-19T23:33:29.713Z"
  }
}
```

## What the picture shows

**1. View:** The camera is at height about 9 (display y), looking north-northeast (heading 19.7°) and tilted about 17° down, with a 40° field of view. The viewed and current room is Old East Road (map id 117092). The player's figure stands on the cobbles in the lower centre, so the player is most likely in that room.

**2. What is drawn:**
- **Ahead, centre:** a tall gabled house with a pale beige/grey plaster wall and ochre thatched roof. It has two dark-brown framed windows on the lower wall and small stub details under the eaves.
- **Base of the centre house:** the lower wall is covered with dark green and brown blotches, like ground texture showing through the plaster. A grey ledge or step runs along the base.
- **Left, near:** a large thatched building with a brown wooden door on its front face.
- **Right, far:** a blue half-timbered house with a thatched roof, and a stone wall or low ruin at the far right edge. A lamp post stands on the right side of the street.
- **Ground:** grey-beige cobblestones across the whole view.
- **Props:** a dark stone or wooden post and a small cross-like post on the right side of the street.
- **Figure:** a dark cloaked figure stands centre-low with a cyan ring under its feet.
- **Overlay:** a translucent brown tint covers the right half of the street and a large brownish slab fills the bottom right corner.

**3. What looks wrong against the request:** The request says the house flickers because terrain conflicts with its wall. The centre house's lower wall, just above the grey ledge, shows terrain-coloured green and brown patches. That is the clash: ground geometry or texture is poking through the wall base, which matches the flicker. The wall should stand cleanly on the ground with no terrain showing through.

Also seen: the translucent tinted overlay across the right street and the brown slab at bottom right look like ghosted or misplaced pieces. A greenish slab sits at the bottom edge near the left.

**4. Likely target:** Old East Road (117092) is the only captured room, so the request almost certainly points at this room's centre house. Confidence is moderate on the room and fairly high on the wall-base clash. Whether the house belongs to this room or a neighbour is a guess.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- House and ground meet cleanly without flashing during motion. Preserve uphill support and clear street access.

### Investigation, 2026-12-20

Old East Road 117092. Terrain conflict is the reported explanation. Isolate terrain, retaining surfaces, plinth and wall separately to establish which surfaces overlap.

See [House kit acceptance](../../../plan/house-kit-track.md#topic-acceptance).

## Processing and acceptance

Keep with the held Bree prototype for diagnosis. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype evidence. The frame terrain and retaining face shared a plane. 7bc9184e3a returns the wall to its measured face. Compare successive street views.

2026-12-20 local prototype. The low street view shows a single stone base and no alternating earth patch in storage/bree-slopes1/flicker.png. A still cannot settle moving-camera flicker. Recheck in play.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1481.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Test active-storey ownership and shared supports during the requested pan. Keep individual visual acceptance pending.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): stills cannot show this: flicker needs a slow pan and zoom. 117092-player is also mostly covered by a thatched roof's camera cut-away; the stone ground-floor wall it shows has none of the request's orange/black terrain patches, and 117092-overview shows only roofs.
Missing view: room 117092, street eye height facing the half-timbered house wall, a recording with a slow pan and zoom in both directions, then toward the West Gate and back
Capture plan: d74ec1cda27302497a09aa0a1365d516412e9b81424b77240c78e1a0fc2ec0c1

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: structure_dial_smoke
- remaining: flicker can only be judged live
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

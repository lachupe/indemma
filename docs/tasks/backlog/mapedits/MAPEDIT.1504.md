---
id: "MAPEDIT.1504"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "58c2b165b6ed958f79fedc30418468e9"
requested_at: "2026-12-19T23:49:48Z"
topic_plan: "docs/plan/house-kit-track.md"
verification: {"visual": "From 11214 east show a small stone sentry building without a tall pointed tower or outdoor hatch. Inside 93651 show the hidden descent when revealed. Return through the west door."}
fast_check: "Trace the hand override for 93651 and verify west door ownership and down to 93650."
deep_check: "Compare the original and east eye views. Check the oak door, four slit openings, enclosed interior and hidden trapdoor from both sides of the threshold."
landed: "cc159cf77cc9 2026-12-22"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["lid_seat_smoke", "kit_load_smoke"], "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "cc159cf77cc9 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 cc159cf77cc9 96c353afb7377885 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1504 — Well, fuck, again. East is somehow a tower, exit down which is INSIDE the building is out there in t

## Request and captured context

```json
{
  "context": {
    "current_room": "11214",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11214"
  },
  "created_at": "2026-12-19T23:49:48Z",
  "description": "Well, fuck, again. East is somehow a tower, exit down which is INSIDE the building is out there in the outdoor world. etc",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 250424,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 38.3,
      "looking_down_degrees": 40.2,
      "position": [
        3515.2,
        31.47,
        2215.35
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "58c2b165b6ed958f79fedc30418468e9",
  "rooms": [
    {
      "authored": {
        "centre": [
          247,
          -172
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
          247,
          -172,
          0.48170006275177
        ]
      },
      "key": "mume:1258012",
      "map_id": "11214",
      "mmapper_cell": [
        213,
        -185,
        0
      ],
      "name": "Approaching the North Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:49:54.537Z"
  }
}
```

## What the picture shows

**View:** The camera looks northeast (heading 38.3°, north is 0°) from above at about 40° below horizontal, with a 40° field of view. The viewed and current room is 11214, "Approaching the North Gate of Tharbad." The player figure stands at the centre-bottom of the frame, on a dark paved road.

**What is drawn:**
- **Ground:** Pale green grass and olive scrub cover the left and upper areas. A dirt track winds from the left edge, curves through the middle, and runs up toward the top centre. Bare tan earth covers the lower right.
- **Player's road:** A dark, shadowed stone-paved patch sits directly under the player, next to the track.
- **Tower (east/northeast of the player, mid-right):** A tall, square, grey stone tower with a pointed roof stands on the tan ground.
- **Gatehouse and wall (far right, top):** Pale stone blocks and an arched brown wooden door sit beside the tower, with a low crenellated wall running toward the castle.
- **Castle (lower right):** Large grey walls, round crenellated towers and a flat-roofed keep fill the lower-right corner, close to the camera.
- **Water:** A dark teal lake fills the upper right.
- **Label and marker:** A flat, pale grey square lies on the ground between the player and the tower, with a small floating label reading roughly "PEGS." It is at ground level.
- **Props:** Dark shrubs and bushes are scattered across the upper middle, and an olive bush cluster sits left of the player.

**What looks wrong against the request:** The request says the east exit leads to a tower, and that a down exit which is inside the building appears outdoors. The tower does stand east of the player, which fits the first part. No down-exit arrow or marker is visible on the tower. The grey slab near the tower, with its label, is the most likely stand-in for the down exit, which should sit inside the building, not on open ground.

**Also seen:** The grey label slab floats at ground level outside any building. Nothing else looks clearly broken.

**Likely target:** Room 11214, "Approaching the North Gate of Tharbad," is the only captured room. The tower to the east and the grey marker near it are the likely pieces. Confidence is moderate. The label and marker could be a debug overlay rather than an exit. No other room ids were captured.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The east structure encloses its down way. The outside approach shows no exposed indoor descent.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for house prototype review. Preserve the Fornost exterior and entrance. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1504.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype 877ce61513 hides the indoor hatch from the street. Confirm inside and outside after returning. Keep individual visual acceptance pending.

## Verification 2026-12-21: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the same freestanding pointed tower still occupies the eastern approach in 11214-player and side-east. The outdoor down marker has disappeared, but there is no interior view showing the down exit inside the building.

Look at: 11214 facing east across the end of the paving, then inside the east building looking down at the descent.

Pictures:
- <storage>/topics/feat-633/six-landed030/MAPEDIT.1504/11214-player.png
- <storage>/topics/feat-633/six-landed030/MAPEDIT.1504/11214-side-east.png
- <storage>/topics/feat-633/six-landed030/MAPEDIT.1504/11214-down.png
- <storage>/topics/feat-633/six-landed030/MAPEDIT.1504/11214-overview.png

## Note 2026-12-21

The player questioned the tower itself as well as the hatch. The former ready-model choice from MAPEDIT.1320 is still pinned to Stonewatch_Tower.glb at mume:7600984 in layout_hand.json. Reconcile this with the newer report and the rectangular sentry box described by 93651. Preserve its western oak door, slit windows, inside-only hatch down to 93650, and world placement under MAPEDIT.474. Check from 11214 before and after the return.

## Note 2026-12-21

Prototype cc98183496 and f81a50c76d. Replaced the pointed tower with a low stone box, four narrow reveals and a single oak leaf, registered for door fitting and masonry support. The world plot and hidden hatch are unchanged. The layout check retains the known offset to the dungeon frame at 93650. Check the west door, descent and return on a fresh bake.

## Note 2026-12-21

Prototype e331e40f53d1 preserves full sentry house. Replay found 48 m² of new water under it with west door and centre dry. Still needs baked picture and entry/return check.

## Note 2026-12-21

Prototype 82d1d9154348. The inlet turns under the full sentry building. Generated quays clear its west approach. 48 m² of new wet cells below the house. Still requires fresh 11214 east, slit windows, oak door, hidden descent and return views.

## Note 2026-12-21

Sentry and causeway baseline 103 checks passed. Closed 39 hits, open 0 both ways. Current map reports plank, so repeat on prototype bake with oak. Evidence storage/topics/feat-633/review-43/sentry-walk.txt.

## Note 2026-12-21

afb65a4885 GPU smoke rendered a green hobbit door instead of sentry. KitLoad missed sentry_box.tscn after startup. Runtime correction on fix/tharbad-sentry-load-1221, needs kit_load_smoke and repeat sentry / oak / inside. Evidence storage/topics/feat-633/review-43/tharbad-win1221r/run/godot.log.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the place the words name. 11214-side-east shows the east building is now a low stone sentry box with a single oak door and four slit windows, with no tall pointed tower, and 11214-down shows only the outdoor approach with no outdoor hatch; 11214-player and 11214-overview show the same east box, but no picture goes inside the building 93651 to show the hidden exit down/descent, and the return through the west door is not shown.
Missing view: room 93651, inside the east sentry building, eye height looking down at the hidden descent/hatch, then back out through the west door
Capture plan: 2a420743291562b6d644ea833a2bac459b6de251fd7c11d15f1500fc36caec90

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: lid_seat_smoke, kit_load_smoke
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

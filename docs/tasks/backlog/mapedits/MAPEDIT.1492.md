---
id: "MAPEDIT.1492"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "62c89e0d504f8cc6511328eefa012671"
requested_at: "2026-12-19T23:41:54Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check the gate mesh, visible thickness and distance transitions in both states."
deep_check: "Revisit 120219 at the reported camera and from adjacent rooms after exit and return. East Gate bars read clearly at the reported angle and distance, with an unobstructed opening when open."
landed: "cc159cf77cc9 2026-12-22"
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["structure_dial_smoke"], "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "cc159cf77cc9 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
implementers: ["House kit"]
asked_user: "2026-12-24 cc159cf77cc9 8572795801eae434 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1492 — Seriously? This is the east gate? The gate itself has so thin bars, that they disappear

## Request and captured context

```json
{
  "context": {
    "current_room": "120219",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120219"
  },
  "created_at": "2026-12-19T23:41:54Z",
  "description": "Seriously? This is the east gate? The gate itself has so thin bars, that they disappear",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 185972,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 76.5,
      "looking_down_degrees": 18.7,
      "position": [
        3522.88,
        4.23,
        1266.43
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "62c89e0d504f8cc6511328eefa012671",
  "rooms": [
    {
      "authored": {
        "centre": [
          247,
          -114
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
          247,
          -114,
          0
        ]
      },
      "key": "mume:4543235",
      "map_id": "120219",
      "mmapper_cell": [
        247,
        -114,
        0
      ],
      "name": "East Gate of Bree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:42:00.479Z"
  }
}
```

## What the picture shows

**View:** The camera stands on the flat dirt ground inside Bree, a little south-west of the east gate, and looks roughly east-north-east (heading 76.5°). It is about 4 units above the ground and tilted down about 19°. The player's figure stands in the foreground centre, with a cyan selection ring at its feet. The viewed room is 120219, East Gate of Bree.

**What is drawn:**
- **Ground:** Flat tan dirt fills the foreground and the centre. To the left, the ground drops to a grey-green flat that may be grass or water. To the right, the ground is grey-green.
- **Gate (centre, middle distance):** Two grey stone wall sections, built from rounded blocks, flank a gate opening. In the opening are a dark wooden frame and thin dark vertical posts with a cross beam. Beneath the gate, two black rectangular openings sit low in the wall to the right of centre.
- **Left of gate:** A dark wooden gate leaf stands open against the wall, with a small wooden post and sign.
- **Right:** A tall black iron lamp post stands in front of a longer stone wall that runs off to the right and curves back.
- **Far:** Wooden rail fences and posts line the road beyond the gate. Green hedges and bushes sit to the left. A large mossy boulder occupies the far left edge. Beyond is a flat grey-green plain under a grey sky.

**What looks wrong against the request:**
- **Gate bars (centre):** The gate's vertical posts and cross rails are drawn as very thin dark lines. From this distance they nearly vanish into the background, matching the complaint that the bars disappear. They should be thicker, bar-like members that read clearly.
- **Also seen:** The black rectangles under the gate look like gaps or holes in the wall base. The gate leaf on the left is a solid dark block that does not match the open thin-barred gate. The wall blocks look like separate rounded stones with visible seams.

**Likely target:** Room 120219, East Gate of Bree (high confidence). The request concerns the gate piece in the centre of the view, not any other room, since this is the only captured room.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- East Gate bars read clearly at the reported angle and distance, with an unobstructed opening when open.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype evidence. 6b5acc258b fits bars to both hinges. Closed and open pictures in <storage>/bree-panels1. Both leaves moved and both directions respected closure in the offline test.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1492.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Use the East Gate visit in bree_houses_probe.gd. Check open and closed bars at the original distance. Keep individual visual acceptance pending.

## Outcome pending visual review, 2026-12-21

Earlier preview kit-lens-shots/gate.png shows closed bars at 76.5 degrees. bree-next.log measured half gap zero closed and 1.07039 open. Confirm the new release from this camera before acceptance.

## 2026-12-24 House kit

The barred pair is replaced in FEAT.739 (feat/house-kit-all-1223): a stone gate with two iron leaves, solid plates to 1.3 m, four cross rails of 10 cm, 13 uprights. After the next bake compare with the request's camera at 120219, open and shut.

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: structure_dial_smoke
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

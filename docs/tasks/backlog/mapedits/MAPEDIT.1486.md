---
id: "MAPEDIT.1486"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4b9b433189eef13b67e7be5e54884d52"
requested_at: "2026-12-19T23:36:28Z"
verification: {"visual": "Check every requested change in the reported room and inspect the whole room"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check current frame membership, the north exit and reciprocal route before changing layout."
deep_check: "Revisit 117712 at the reported camera and from adjacent rooms after exit and return. The north way reaches an adjacent house entrance without a remote arrow. Preserve the route to 117717 through the requested instance."
landed: "3695962465 2026-12-21"
implementers: ["a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "remaining": "no arrow seen in pictures", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "3695962465 2026-12-21", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 3695962465 bb8cb89a7b1cc326 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1486 — Why is exit north jumping somewhere with an arrow connection? This should about never be the case. I

## Request and captured context

```json
{
  "context": {
    "current_room": "117712",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117712"
  },
  "created_at": "2026-12-19T23:36:28Z",
  "description": "Why is exit north jumping somewhere with an arrow connection? This should about never be the case. In this situation add a house to the north. Make the house an instance.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "5e8f0d0d2c73a746caf0433b5dd4324d7b65824ab1f7f8bce9685eb636ac0918",
    "source": "map"
  },
  "picture": {
    "bytes": 142388,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 359.6,
      "looking_down_degrees": 43.3,
      "position": [
        3504.41,
        62.34,
        1161.95
      ]
    },
    "format": "webp",
    "height": 913,
    "width": 1669
  },
  "request_id": "4b9b433189eef13b67e7be5e54884d52",
  "rooms": [
    {
      "authored": {
        "centre": [
          245,
          -104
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
          245,
          -104,
          0.91304349899292
        ]
      },
      "key": "mume:8339377",
      "map_id": "117712",
      "mmapper_cell": [
        245,
        -103,
        0
      ],
      "name": "Cobblestone Avenue"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-19T23:36:33.850Z"
  }
}
```

## What the picture shows

**View:** The camera looks almost straight north (heading 359.6°) from high above, tilted down about 43° at a height of about 62. The viewed room is Cobblestone Avenue (117712), which is also the current room. The small figure on the cobbled courtyard near the picture centre is probably the player, but that is a guess.

**What is drawn:**
- **Centre:** A sandy dirt road runs north to south with wheel ruts. Its surface is flat.
- **South-centre:** A cobbled courtyard with a low wall on its north side. Below it sits a large brown-roofed building with a wooden-looking roof.
- **North-centre:** A stone-walled yard with an arched door in a stone building. Further north are a wall, a grey stone path and a larger brown-roofed building with a door.
- **East (right):** A thatched building with a stone base, hedged on its west side. Further east is a walled plaza with a round well-like feature and a dark-roofed building.
- **Far east and south-east:** Orange-brown stepped lines and small cone markers trail across the grey-green ground, with a translucent grey-green slab beneath them. These look like exit arrows.
- **West:** Several timber-framed houses with yellow and brown roofs, and hedges.

**What looks wrong against the request:**
- The north exit does not reach the room directly north. Its arrow runs north-east, away from the road, toward the cone markers at upper right. The request says the exit should almost never jump like this, so this arrow is the wrong connection.
- The open dirt area north of the stone yard, around the road's north end, is where the new north house should be. It is currently empty.

**Also seen:**
- Arrows and the translucent slab float over the east ground, not on a room tile.
- The cone markers sit in a line away from any room.
- The hedges and walls around the courtyard appear to overlap the neighbouring buildings.

**Likely target:** Cobblestone Avenue (117712), with high confidence. The north exit's arrow connection to the east is the piece the request points at, with moderate confidence. No other captured rooms appear in the context.

_Read at intake on 2026-12-20 from the player's picture of the view (claude-haiku-5-5); the original is linked below._

## Acceptance

- The north way reaches an adjacent house entrance without a remote arrow. Preserve the route to 117717 through the requested instance.

See [Bree prototype boundary](../../../plan/house-kit-track.md#prototype-boundary-2026-12-20).

## Processing and acceptance

Hold for the Bree prototype check. Keep out of landing batches. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

2026-12-20 local prototype evidence. The courtyard lies three plots east and two north. The directly adjacent plot already holds Mahadewi’s Garden and the study above. The courtyard and Taphouse connect to each other. Preserve both routes and the garden when resolving the layout. No move applied.

2026-12-20 local prototype, pending review. 117712 north and 117717 south closed logically while the scene had zero leaves and zero hits in the closed passage. See <storage>/house-lane.log and <storage>/bree-slope1/1486.png. The arched entrance reading erased a working door. 1b17b8ce82 fixes the bake rule. The leaf needs regenerated data and the offset of 48 m east and 16 m north between mouths still needs the requested instance. Do not cover the occupied garden.

2026-12-20, local prototype a7ed1c322c. Local 1b931fc04e moves the Small Courtyard and Taphouse into space:bree-taphouse. The placement check reports the two crossing directions and the pre-existing Sanctum crossing because the checker cannot join different frames. Verify in the regenerated game before acceptance.

2026-12-20, regenerated prototype only. The second trial shows a separate working entrance from 117712 into 117717 and an open passage to 117718. Closed blocks movement and open allows crossing both directions. See storage/bree-fit1/front.png, court.png and tap.png. The small frontage and sparse surroundings need visual review.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1486.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the integrated House Kit at 31244c7133. The user's package approval replaces the prototype hold. Prototype 1b931fc04e puts the courtyard and Taphouse in the nested instance. Check both crossing directions. Keep individual visual acceptance pending.

## Retake 2026-12-21

The verifier could not answer from the pictures (tools/verify_tickets.py apply): 117712-player and overview show a small roofed house immediately north on the cobbles with no remote arrow. Side-north shows its door. All three are outside, so none shows the requested instance or where the door leads.
Missing view: Enter north from 117712. Show 117717 at eye height looking south from inside the instance toward the return door, then the return to 117712 at player height facing north.
Capture plan: 29c34449193494de269f305b42cb6c152a5ab8ce8b189426c1e940a3ddfdee96

## Note 2026-12-21

Offline route rechecked on prototype 69338af90e with the existing bake. The house north of 117712 led to space:bree-taphouse. Closed blocked both ways (39 hits), open admitted both ways (zero hits); the western arch to 117718 and return worked. One door owner, no prop swing hits. Retake remains for the inside view facing south and the return facing north. See storage/topics/feat-633/review-43/offline.log.

## Note 2026-12-21

Bree Taphouse retake. A direct 117717 start initially failed three wall checks before meshes loaded. Waiting on render hooks preserves the visibility test and passes 30 checks. The courtyard entry route passes 126 checks. Keep open for pictures.

## Note 2026-12-21

Offline route 117712 north through 117717 west to 117718 and back to 117712 passed in the full 17-street walk. Prior open/closed door and arch checks passed. Still needs matched courtyard and return screenshots. Evidence storage/topics/feat-633/review-43/complete-walk.txt.

## Note 2026-12-21

Cold start directly in 117717 also passed 30 checks. West and return arch both at world height 4.1 m despite differing local floors. Could not reproduce stale holder visibility. No visibility code change warranted. Evidence storage/topics/feat-633/review-43/courtyard-cold.txt.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): three asks are visible, the fourth is not: 117712-player and 117712-play-north show a small cream house with an arched door standing at the north end of the cobbled yard, and no exit arrow jumps off north any more (the request showed an arrow line to a far room); 117712-close shows the house's door from above. No picture goes inside the house, so whether it is an instance (117717) cannot be seen; 117712-side-north is only a blind close-up of the door.
Missing view: enter north from 117712: room 117717 at eye height looking south from inside the instance toward the return door, then the return to 117712 at player height facing north
Capture plan: 27bb52d46d954264ba95934c8e628b25466bf555a341e515df7693cc1a658713

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- remaining: no arrow seen in pictures
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

---
id: "MAPEDIT.1768"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "88f0850d72911bcd71820bcb38d3895d"
requested_at: "2026-12-29T19:40:14Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "From 120219 the shut gate stands in its arch with the rooms beyond undiscovered"}
topic_plan: "self"
fast_check: "gate_unknown_beyond_smoke"
deep_check: "landing gate of the joined client branch"
landed: "2222124ed5ea 2026-12-30"
landed_work: "352c23dcf063"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "fresh indemma-reviewer aff4eb5032755f767", "model": "opus", "day": "2026-12-30", "sha": "67464d597f4b", "verdict": "land", "check": ["gate_unknown_beyond_smoke"], "source": "storage/topics/mapfix-1230/review-1611-1768.md", "landed": "2222124ed5ea 2026-12-30", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
visual_proof: {"landed": "2222124ed5ea 2026-12-30", "scope": "2254fb8d70554fdfbf7c313df0a457e85c7b93b53b65846b8b0466725e7d8d4b", "cameras": ["120219|3536:1.55:1264:92.2:-8.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1768/b5e9b0a69bb8498a7afff25406d6bb8d903e163c5b02921138d76e89afcf5c5d-2026-12-30-120219-player.png", "<keep>/finds/after-pictures/MAPEDIT.1768/a0d7f27daccd7c21d84343c197090aa9a8f60477f837884389fb779cf620768f-2026-12-30-120219-play-east.png", "<keep>/finds/after-pictures/MAPEDIT.1768/1406f25def3768950439c6b0b8115a4e8965ad6d6378f6d2e60c0e8a3a56a18d-2026-12-30-120219-side-east.png", "<keep>/finds/after-pictures/MAPEDIT.1768/753b86b21efbfb2e52ef4898a377ec04c84f098046cf748586459823597c3037-2026-12-30-120219-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1768/dffa941a96b70b9d111932553c37bc94536b078a4d2292cae20d53c543b59831-2026-12-30-120219-close.png"], "condition": "From 120219 the shut gate stands in its arch with the rooms beyond undiscovered", "head": "67464d597f4b343dfd0630fc2d883b69fdd11f14", "reason": "120219-player: from the reported camera both leaves of the shut gate stand in the east arch. Taken with a discovery profile that knows only the rooms inside the gate; 120219-overview shows the rooms east of it undrawn."}
closed: "2026-12-30"
---

# MAPEDIT.1768 — Where is the gate?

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
  "created_at": "2026-12-29T19:40:14Z",
  "description": "Where is the gate?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 124258,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 92.2,
      "looking_down_degrees": -8.8,
      "position": [
        3536,
        1.55,
        1264
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "88f0850d72911bcd71820bcb38d3895d",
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
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T19:40:20.444Z"
  }
}
```

## What the picture shows

**View:** The camera stands at the eastern-facing side of the room, heading about 92° (east), tilted down about 9°, at a height of about 1.5. The player (Idwar) is in the viewed room, East Gate of Bree (map id 120219), which is the current room.

**What is drawn:**
- **Ahead (east):** A large grey stone wall with a central round-topped archway. Through the arch is a dark night sky and a dim, dark ground area.
- **Ground:** Dark, worn paving in the foreground, with a faint circular pattern near the bottom centre.
- **Figures:** Several guards in red-brown tabards and helmets stand in the foreground, left and right. A bearded man in a brown cloak stands centre, likely the player's avatar. Further back, figures are placed within the arch.
- **Labels in the 3D view:** "Gatekeeper of Bree" (left of centre), "Guard of Bree" (two, centre), and "Bree guard" (three, left and right).
- **Other:** A small minimap in the top right shows nearby rooms, including Guard Tower and Lodging Foyer. The room text lists exits north, east (in brackets, meaning closed), south and west.

**What looks wrong against the request:** The request asks where the gate is. The archway is visible, but no gate leaf or door panel is drawn in the opening; it shows only night sky. The chat says "The gate seems to be closed" and the exit "east" is bracketed, so a closed gate should be drawn in the arch. This is a guess from the picture.

**Also seen:** Figure labels float in mid-air over the wall and archway, and the foreground guards overlap the camera's view of the ground.

**Likely pieces:** The room East Gate of Bree (map id 120219), with the east exit and its gate door, is the most likely target. Confidence is high for the room and moderate for the missing gate door.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- With the rooms beyond undiscovered, a shut town gate shows its leaves from the side the player stands on, as Bree's gate does from 120219.
- A gate or door never shows two sets of leaves and never none, also while the room beyond appears or leaves.
- A hidden way that discovery does not show stays undrawn.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1768.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 2222124ed5ea · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 2222124ed5ea
- verdict: land
- check: gate_unknown_beyond_smoke
- remaining: none
- source: <storage>/tmp/hardening/review-1768b.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Retake 2026-12-30

The verifier could not answer from the pictures (tools/verify_tickets.py apply): 120219-player shows the shut gate in its arch, but the picture was taken with every room known; the request was made with the rooms beyond undiscovered.
Missing view: 120219, the reported camera facing east at eye height, with discovery on and the rooms east of the gate undiscovered
Capture plan: 19de7acac8958fad93e058fd9159f9d1f61a03177d5caa2bb694bd4aa23475f6

## Independent review 2026-12-30 · 67464d597f4b · fresh indemma-reviewer aff4eb5032755f767

- reviewer: fresh indemma-reviewer aff4eb5032755f767
- model: opus
- day: 2026-12-30
- sha: 67464d597f4b
- verdict: land
- check: gate_unknown_beyond_smoke
- source: storage/topics/mapfix-1230/review-1611-1768.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Verification 2026-12-30: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1768/b5e9b0a69bb8498a7afff25406d6bb8d903e163c5b02921138d76e89afcf5c5d-2026-12-30-120219-player.png
- <keep>/finds/after-pictures/MAPEDIT.1768/a0d7f27daccd7c21d84343c197090aa9a8f60477f837884389fb779cf620768f-2026-12-30-120219-play-east.png
- <keep>/finds/after-pictures/MAPEDIT.1768/1406f25def3768950439c6b0b8115a4e8965ad6d6378f6d2e60c0e8a3a56a18d-2026-12-30-120219-side-east.png
- <keep>/finds/after-pictures/MAPEDIT.1768/753b86b21efbfb2e52ef4898a377ec04c84f098046cf748586459823597c3037-2026-12-30-120219-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1768/dffa941a96b70b9d111932553c37bc94536b078a4d2292cae20d53c543b59831-2026-12-30-120219-close.png

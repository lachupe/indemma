---
id: "MAPEDIT.1795"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ac2a07267e63be5b1398a0c8b9b2e285"
requested_at: "2026-12-30T00:20:24Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Set a target or a door: its button lights up briefly", "visual": "Seen in the game: its button lights up briefly"}
topic_plan: "self"
fast_check: "door_row_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "51274e2e0ca0 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["hud_on_change_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "51274e2e0ca0 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "51274e2e0ca0 2026-12-30", "scope": "34436475f632a586ffc2ce770a4ceb1a426c2ef40d70fca3c5de31d597a29909", "cameras": ["17701|1983.92:9.86:828.64:347:21.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1795/62c770aed1b0274fdb9aa1046e8303a4cbf44f53497176e750809dbb815ac5d4-2026-12-31-17701-player.png", "<keep>/finds/after-pictures/MAPEDIT.1795/018a1201aa99b2d5c5b565a6bcf5e3bed33a42c9dfe5a2adceb566d1787b489a-2026-12-31-17701-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1795/cf8551e35682e72cdb56078133c4af03bf5aa3a1ce3e48971d9acfa6326e34e0-2026-12-31-1-before-target.png", "<keep>/finds/after-pictures/MAPEDIT.1795/f6dd2d9dd28246164c619226552ce4b7cdb1c1dd4e5aeba58aff90c4a4d27506-2026-12-31-2-target-set.png", "<keep>/finds/after-pictures/MAPEDIT.1795/5ff830b99ae9234d12fbe4ba19bc0e0bd6706a36c7c2d64ea93632c97f316466-2026-12-31-3-later.png", "<keep>/finds/after-pictures/MAPEDIT.1795/6bc1f0c4ca6b1d4edc7b557150a67c9ab1ce79fd1a4d119f4f4741b092e3feb8-2026-12-31-door-set.png"], "condition": "Seen in the game: its button lights up briefly", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "yes: the variable's button lights up with a gold rim and fill at the moment of setting: 'target: Orc' (2-target-set), plain again later (3-later), and 'door: u - exit' (door-set), lower right"}
closed: "2026-12-31"
---

# MAPEDIT.1795 — we need s sort of message for the moment when we set target or set door, or the variable blinking

## Request and captured context

```json
{
  "context": {
    "current_room": "17701",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17701"
  },
  "created_at": "2026-12-30T00:20:24Z",
  "description": "we need s sort of message for the moment when we set target or set door, or the variable blinking",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 138978,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 347,
      "looking_down_degrees": 21.8,
      "position": [
        1983.92,
        9.86,
        828.64
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "ac2a07267e63be5b1398a0c8b9b2e285",
  "rooms": [
    {
      "authored": {
        "centre": [
          150,
          -86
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
          150,
          -86,
          0.884638249874115
        ]
      },
      "key": "mume:6121836",
      "map_id": "17701",
      "mmapper_cell": [
        150,
        -86,
        0
      ],
      "name": "Plains"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:20:30.294Z"
  }
}
```

## What the picture shows

**View:** The camera stands at the player's position, at about 10 units height, looking roughly north (heading 347, slightly west of north) and tilted down about 22 degrees. The viewed and current room is Plains (map id 17701). Agronom stands on grass just south of the door.

**What is drawn:**
- **Ground:** grass and dirt in greens and browns, with a bright blue-ringed marker under the player's feet.
- **Ahead (north), centre:** a dark brown wooden door or gate, set into a low, reddish-brown wooden fence that runs left and right. A large dark tree trunk rises behind and above it.
- **Above the door:** a yellow label "W Q" and a small yellow down-arrow on the door face.
- **Left (west), near ground:** a large cyan arrow pointing left, with a yellow "A" label.
- **Right and left sides:** dense bushes and hedges, with fallen logs or dark timbers on the ground.
- **Figure:** the player character, Agronom, standing in front of the door.
- **HUD:** the status line reads "W [door]" and "D (spike)". Bottom right shows "target: —" and "door: w · tangle". The minimap sits top right.

**What looks wrong against the request:** The request asks for a message when target or set door is set, or when the variable blinks. The picture shows the target field empty ("target: —"), while the door field already reads "w · tangle". No blinking or flashing element is visible in this static frame, and no message appears on screen. The bug report box at the bottom holds the typed text, not a feedback message.

**Also seen:** The door and fence appear to sit on the ground without a clear base, and the cyan arrow and "A" label float in the open grass without a clear exit link.

**Likely target:** Plains, map id 17701 (current and viewed room). Confidence is high for the room. Confidence in the blinking or door-state element is low, since it cannot be seen in a still image.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Set a target or a door: its button lights up briefly.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1795.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 1ada1afa6cc2 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 1ada1afa6cc2
- verdict: land
- check: door_row_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-b.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: hud_on_change_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1795/62c770aed1b0274fdb9aa1046e8303a4cbf44f53497176e750809dbb815ac5d4-2026-12-31-17701-player.png
- <keep>/finds/after-pictures/MAPEDIT.1795/018a1201aa99b2d5c5b565a6bcf5e3bed33a42c9dfe5a2adceb566d1787b489a-2026-12-31-17701-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1795/cf8551e35682e72cdb56078133c4af03bf5aa3a1ce3e48971d9acfa6326e34e0-2026-12-31-1-before-target.png
- <keep>/finds/after-pictures/MAPEDIT.1795/f6dd2d9dd28246164c619226552ce4b7cdb1c1dd4e5aeba58aff90c4a4d27506-2026-12-31-2-target-set.png
- <keep>/finds/after-pictures/MAPEDIT.1795/5ff830b99ae9234d12fbe4ba19bc0e0bd6706a36c7c2d64ea93632c97f316466-2026-12-31-3-later.png
- <keep>/finds/after-pictures/MAPEDIT.1795/6bc1f0c4ca6b1d4edc7b557150a67c9ab1ce79fd1a4d119f4f4741b092e3feb8-2026-12-31-door-set.png

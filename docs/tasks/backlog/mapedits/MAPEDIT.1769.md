---
id: "MAPEDIT.1769"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "050f3a001dc7ccd53926dbeb83da4ab1"
requested_at: "2026-12-29T19:40:38Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Switch to first person in a room with several people, then in a fight"}
topic_plan: "self"
fast_check: "first_person_smoke"
deep_check: "first_person_smoke"
landed: "7749ea524e08 2026-12-30"
landed_work: "81492117f3b2"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["first_person_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "7749ea524e08 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "7749ea524e08 2026-12-30", "scope": "e65168d434b9340ccc2cfb36a066ffa6a6cd289d82c9bbafdf270fe6e0b8abee", "cameras": ["120219|3536:1.55:1264:92.2:-8.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1769/c43e77660f29d5700d5519732fce1e629d8d68237cefa0cc3d94e61751cdead4-2026-12-31-120219-player.png", "<keep>/finds/after-pictures/MAPEDIT.1769/20a74c43230a9cc7efd112335e0ee2189dc20bf4946aa51b2d316cb7cfb74bfa-2026-12-31-120219-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1769/3ede38c4d8bba6f59b452c706fdc0339df89e8f57b921f42255f8f2680a3f4ac-2026-12-31-fight-1-high-before.png", "<keep>/finds/after-pictures/MAPEDIT.1769/d1e610162629729dd356bd81eb730baafac694b198badddd20000c8505100e60-2026-12-31-fight-2-first-person.png", "<keep>/finds/after-pictures/MAPEDIT.1769/8e1817d05c6e2b84e27b887f38257fc79f874dae5bd0a1e96567a4cbb9a9ef56-2026-12-31-fight-3-high-after.png", "<keep>/finds/after-pictures/MAPEDIT.1769/2ec2b0c7521257987435ce242d0eddfdbd34d2439c7315b170a4feabfaaa3b43-2026-12-31-floor1-1-high-before.png", "<keep>/finds/after-pictures/MAPEDIT.1769/5f3ffca905ad9188cb6a1779eb9076ccff99f654636a4cad952c184f8fb86a0a-2026-12-31-floor1-2-first-person.png", "<keep>/finds/after-pictures/MAPEDIT.1769/3d8daab4f7986217cbaa586830d5f2001c93586085f029d9a80f579857fe351f-2026-12-31-floor1-3-high-after.png", "<keep>/finds/after-pictures/MAPEDIT.1769/34f8e4389c0ab0361e61c5356639dc2965b691ca1cc634ffe3c6316ac5378a2b-2026-12-31-floor3-1-high-before.png", "<keep>/finds/after-pictures/MAPEDIT.1769/7fcc7aebe2a43192e72c0b8ec19c0e1c7434536d105baf1d5ef741a2d9a8ae49-2026-12-31-floor3-2-first-person.png", "<keep>/finds/after-pictures/MAPEDIT.1769/683c5905fa787b23642cdbc9c87a4e2ac589076847c3db18fd3f9f96c58364d2-2026-12-31-floor3-3-high-after.png"], "condition": "Switch to first person in a room with several people, then in a fight", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "yes: nobody turns or moves on the switch. Cropped 4x, every figure has the same place and facing in 1-high-before and 3-high-after (floor1, floor3); only idle animation differs. In 2-first-person they face you because they already did in 1-high-before. In fight the soldier and the orc keep their places, facing and line, and the soldier keeps his back to you in first person; the dog in 3-high-after is a newcomer."}
closed: "2026-12-31"
---

# MAPEDIT.1769 — We should fix NPCs, they shouldn't all turn around and to you as soon as you turn on FPS mode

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
  "created_at": "2026-12-29T19:40:38Z",
  "description": "We should fix NPCs, they shouldn't all turn around and to you as soon as you turn on FPS mode",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 126490,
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
  "request_id": "050f3a001dc7ccd53926dbeb83da4ab1",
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
    "received_at": "2026-12-29T19:40:44.628Z"
  }
}
```

## What the picture shows

**View:** The camera stands in the East Gate of Bree (room 120219, the viewed and current room) and looks east (heading 92°), slightly downward (-9°). The eye is about 1.5 units up, roughly at a standing person's head height, with a 72° field of view. The player is in FPS mode.

**What is drawn:**
- **Ahead (east):** A tall stone gatehouse arch with a dark, night-blue sky showing through the opening. No gate leaf is visible in the arch.
- **Walls:** Large grey-brown stone blocks form the gate walls on both sides and the top. A stone ground-level floor runs up to the arch.
- **Figures, foreground:** Four or five guards in helmets, red-brown tabards and leather, plus a central gatekeeper in a brown cloak and hood. They fill the lower half of the picture and are close to the camera.
- **Floating labels:** "Bree guard" (left and right), "Gatekeeper of Bree" (left of centre), and two "Guard of Bree" labels stacked in the centre above the arch.
- **Overlay:** A bug-report text box is open at the centre-bottom, partly typed. The chat log shows "The gate seems to be closed." The minimap, top right, shows nearby rooms (Lodging, Guard Tower, Weapon Shop) and a white position dot.

**What looks wrong against the request:**
- The foreground guards, especially the central gatekeeper and the two nearest guards, have their faces and bodies turned toward the camera. The request says NPCs should not all turn to face the player in FPS mode. They should keep their own facing (here, presumably toward the gate or road).
- Also seen: the gate is shown open (empty arch) while the log says it is closed, so the closed gate door may be missing from the model.
- Also seen: the name labels sit on top of the stone wall and overlap each other in the centre.

**Likely target:** The East Gate of Bree, room 120219 (high confidence). The NPC facing behaviour is the reported issue. The missing gate door is a possible secondary issue (low-to-medium confidence).

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Switching into or out of first person moves and turns nobody in the room; a running fight keeps its lines.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1769.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-29 · 81492117f3b2 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 81492117f3b2
- verdict: land
- check: first_person_smoke
- remaining: none
- source: storage/tmp/hardening/review-evening.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: first_person_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1769/c43e77660f29d5700d5519732fce1e629d8d68237cefa0cc3d94e61751cdead4-2026-12-31-120219-player.png
- <keep>/finds/after-pictures/MAPEDIT.1769/20a74c43230a9cc7efd112335e0ee2189dc20bf4946aa51b2d316cb7cfb74bfa-2026-12-31-120219-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1769/3ede38c4d8bba6f59b452c706fdc0339df89e8f57b921f42255f8f2680a3f4ac-2026-12-31-fight-1-high-before.png
- <keep>/finds/after-pictures/MAPEDIT.1769/d1e610162629729dd356bd81eb730baafac694b198badddd20000c8505100e60-2026-12-31-fight-2-first-person.png
- <keep>/finds/after-pictures/MAPEDIT.1769/8e1817d05c6e2b84e27b887f38257fc79f874dae5bd0a1e96567a4cbb9a9ef56-2026-12-31-fight-3-high-after.png
- <keep>/finds/after-pictures/MAPEDIT.1769/2ec2b0c7521257987435ce242d0eddfdbd34d2439c7315b170a4feabfaaa3b43-2026-12-31-floor1-1-high-before.png
- <keep>/finds/after-pictures/MAPEDIT.1769/5f3ffca905ad9188cb6a1779eb9076ccff99f654636a4cad952c184f8fb86a0a-2026-12-31-floor1-2-first-person.png
- <keep>/finds/after-pictures/MAPEDIT.1769/3d8daab4f7986217cbaa586830d5f2001c93586085f029d9a80f579857fe351f-2026-12-31-floor1-3-high-after.png
- <keep>/finds/after-pictures/MAPEDIT.1769/34f8e4389c0ab0361e61c5356639dc2965b691ca1cc634ffe3c6316ac5378a2b-2026-12-31-floor3-1-high-before.png
- <keep>/finds/after-pictures/MAPEDIT.1769/7fcc7aebe2a43192e72c0b8ec19c0e1c7434536d105baf1d5ef741a2d9a8ae49-2026-12-31-floor3-2-first-person.png
- <keep>/finds/after-pictures/MAPEDIT.1769/683c5905fa787b23642cdbc9c87a4e2ac589076847c3db18fd3f9f96c58364d2-2026-12-31-floor3-3-high-after.png

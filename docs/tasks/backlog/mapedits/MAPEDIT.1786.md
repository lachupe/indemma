---
id: "MAPEDIT.1786"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cc25ebcbc694fbbb352c664728fc416c"
requested_at: "2026-12-30T00:09:56Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Right click a figure, thing or door in first and third person: it acts as from the high view", "visual": "Seen in the game: it acts as from the high view"}
topic_plan: "self"
fast_check: "click_views_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "38ea366a32f7 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["click_views_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "38ea366a32f7 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "38ea366a32f7 2026-12-30", "scope": "554f602ff634dce7ac9db0e1c35987230e9c918ca3afc6c8fc50ef68aa72c8f2", "cameras": ["1963|1293:8.5:848:142.6:6.2"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1786/6ebbade727bbba2a16dac5be9f12d0dcb53a4d1f7821f3ab3e8489b26cd45b1e-2026-12-31-1963-player.png", "<keep>/finds/after-pictures/MAPEDIT.1786/45b6f277b11f8fae868fe23a7b4ba8ecdbc16100bbb2c6d13e216f7c953105cf-2026-12-31-1963-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1786/f1c1c09693b032056864d66029e4cf1fe820cabb5173aa711ad32f72a56f6ddf-2026-12-31-person-00-before.png", "<keep>/finds/after-pictures/MAPEDIT.1786/8f6742d30f3d21dc5f12e43b3c5413950034ccca56ce14027a2954bf22f54761-2026-12-31-person-00-right-clicked.png"], "condition": "Seen in the game: it acts as from the high view", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "yes, in first person: before the right click the orc has no ring, after one right click a red target ring lies under its feet, and nothing else in the picture changes. The 'target: name' button at the lower right does not show in either picture"}
closed: "2026-12-31"
---

# MAPEDIT.1786 — right click in fps does not work

## Request and captured context

```json
{
  "context": {
    "current_room": "1963",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1963"
  },
  "created_at": "2026-12-30T00:09:56Z",
  "description": "right click in fps does not work",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 144488,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 142.6,
      "looking_down_degrees": 6.2,
      "position": [
        1293,
        8.5,
        848
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "cc25ebcbc694fbbb352c664728fc416c",
  "rooms": [
    {
      "authored": {
        "centre": [
          107,
          -88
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
          107,
          -88,
          1.50602924823761
        ]
      },
      "key": "mume:1817310",
      "map_id": "1963",
      "mmapper_cell": [
        107,
        -88,
        0
      ],
      "name": "Quiet Fields"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:10:02.759Z"
  }
}
```

## What the picture shows

1. **View:** First-person camera at about height 8.5, standing (the status shows "standing"), looking southeast (heading about 143°, between east and south) and tilted down about 6°. The viewed room is Quiet Fields (map id 1963), which is also the current room.

2. **What is drawn:**
   - **Ground:** Open grassland, green and brown, with tall yellow-green grass in the foreground and a dirt track or path running across the middle distance.
   - **Trees:** A large tree at the right edge, a cluster of trees in the centre, and a line of trees and low hills along the horizon.
   - **Sky and light:** A pale sun near the left horizon, with a hazy sky.
   - **Figures:** A brown fox, labelled "Brown fox", in the lower centre of the view, with a faint target ring under it.
   - **Overlays:**
     - Top-left: character panel (Agronom, HP 394/394, mana 93/93, moves 129/148) and the room title "Quiet Fields #1963".
     - Top-right: minimap with room cells, yellow roads, and labels such as "Black Altar".
     - Centre: a "bug report:" input box containing the text "right click in fps does not work".
     - Bottom-left: chat log of mapedit request messages.
     - Bottom-right: target and door indicators, and an action bar.

3. **What looks wrong against the request:** The request says right click in FPS does not work, but the picture shows no right-click menu or context response in the 3D view. The only open panel is the bug-report box, which is the reporting UI itself. The fox is the nearby mob, not a room piece. Nothing in the 3D scene is clearly broken, and no room geometry is visibly wrong.
   - **Also seen:** The chat repeats "The fence seems to be closed" several times, which is unrelated to the request.

4. **Likely pieces:** The request points at the FPS mouse handling, not at a map room. The only captured room is Quiet Fields (1963), which is the viewed room, and I am confident about that because the header and context both name it. Whether the map itself is involved is a guess (low confidence).

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Right click a figure, thing or door in first and third person: it acts as from the high view.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1786.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-30

The user, 2026-12-30, on the room menu that a right click opens: "But this is the same for high view - right click targets, but if you click on a room, opens a menu. I would just hide this menu for now, btw. Not needed". So: in every view a right click on a thing targets it, and on bare room it does nothing; the menu code and the #menu command stay, hidden from the click only. The minimap has its own menu and keeps it.

## Note 2026-12-30

The user, 2026-12-30: "#menu sounds too ambiguois, shall it be room menu?" The command is renamed to #roommenu.

## Independent review 2026-12-30 · 87eac4041ff0 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 87eac4041ff0
- verdict: land
- check: click_views_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-a.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: click_views_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Retake 2026-12-31

The verifier could not answer from the pictures (tools/verify_tickets.py apply): in first person the right click opens the door's menu and examines the corpse and the sword (Log), but on the person nothing changes: the hint says 'R target' and no target shows, and the figure is not in view
Missing view: first person at eye height, a person in clear view, before and after the right click, with the 'target: <name>' button at the lower right in the picture
Capture plan: 655a51b7e1ab6ee38a7eeb2578ec94dc057ef80841ce71a70ee249875bf6d5a0

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1786/6ebbade727bbba2a16dac5be9f12d0dcb53a4d1f7821f3ab3e8489b26cd45b1e-2026-12-31-1963-player.png
- <keep>/finds/after-pictures/MAPEDIT.1786/45b6f277b11f8fae868fe23a7b4ba8ecdbc16100bbb2c6d13e216f7c953105cf-2026-12-31-1963-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1786/f1c1c09693b032056864d66029e4cf1fe820cabb5173aa711ad32f72a56f6ddf-2026-12-31-person-00-before.png
- <keep>/finds/after-pictures/MAPEDIT.1786/8f6742d30f3d21dc5f12e43b3c5413950034ccca56ce14027a2954bf22f54761-2026-12-31-person-00-right-clicked.png

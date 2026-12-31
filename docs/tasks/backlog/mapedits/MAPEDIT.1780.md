---
id: "MAPEDIT.1780"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fe15adf50061b22e17be1bb9d8b13b7a"
requested_at: "2026-12-29T23:59:21Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Drag an item in the inventory: the equipment figure keeps its size", "visual": "Seen in the game: the equipment figure keeps its size"}
topic_plan: "self"
fast_check: "equipment_doll_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "2b6ce1a6d2c7 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["equipment_doll_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "2b6ce1a6d2c7 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "2b6ce1a6d2c7 2026-12-30", "scope": "5e7c013f22713f872616f707d5da0db6ba67c95e5efd4bc2775877dfa1a65db2", "cameras": ["1701|240:8.58:773.16:0:45.8"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1780/a34a4d4545cdd5ba5211ba078ea94c6ce99716cea3301d42dbd53373e97f7c63-2026-12-31-1701-player.png", "<keep>/finds/after-pictures/MAPEDIT.1780/f36e386b2d420a127839ea7bcd411165914adbc9af3d6a6c5189c1499a9b7457-2026-12-31-1701-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1780/dc9b87005f26550c3aa500404273cc7f8b3537fa5b49dc3f8668f96dc3d72bd1-2026-12-31-1-before.png", "<keep>/finds/after-pictures/MAPEDIT.1780/c05b9c6c53adaf825e2efb38e5669fdaf3cb631c5ea1c9c41ef5a6cbb5891085-2026-12-31-2-row-chosen-and-messages.png", "<keep>/finds/after-pictures/MAPEDIT.1780/fccdce2dfaf50aa03a68e2a36bc0e1efd1c3a47dd2e0bff3796ebed9bfa8d315-2026-12-31-3-dragging-over-the-figure-2.png", "<keep>/finds/after-pictures/MAPEDIT.1780/8b283b02ea4751166d3bbb42bf242e81c5d446426dd8f8c3276b4b09dd0c0d8a-2026-12-31-3-dragging-over-the-figure-5.png", "<keep>/finds/after-pictures/MAPEDIT.1780/08f5f0a49419431359491571072369e5a74b6f724fe59217fa52bd9a96d0a941-2026-12-31-3-dragging-over-the-figure-8.png", "<keep>/finds/after-pictures/MAPEDIT.1780/c26231e29f53c2483c6fd5d50ade511a962e729fa24a2a28b2b6e7ddaa9853e9-2026-12-31-4-dropped-and-refused.png"], "condition": "Seen in the game: the equipment figure keeps its size", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "yes: the equipment figure keeps its size and place in every step; a pixel comparison of the figure area shows no change after choosing a row and after the refused drop, and in the three drag frames only the drag label and the slot highlights change. Only the Ground list on the right moves when messages appear. Seen at one window size only, on a made-up test map"}
closed: "2026-12-31"
---

# MAPEDIT.1780 — the dialog sometimes zooms in on drag and drop

## Request and captured context

```json
{
  "context": {
    "current_room": "1701",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1701"
  },
  "created_at": "2026-12-29T23:59:21Z",
  "description": "the dialog sometimes zooms in on drag and drop",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 150606,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        240,
        8.58,
        773.16
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "fe15adf50061b22e17be1bb9d8b13b7a",
  "rooms": [
    {
      "authored": {
        "centre": [
          41,
          -82.75
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          41,
          -83,
          0
        ]
      },
      "key": "mume:7693954",
      "map_id": "1701",
      "mmapper_cell": [
        41,
        -83,
        0
      ],
      "name": "The Spicy Swordfish House"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T23:59:27.532Z"
  }
}
```

## What the picture shows

**View**

The capture is a 2D screenshot of the Equipment & inventory dialog over the game view, not a 3D map view. The camera data (heading 0, looking down 45.8°, height 8.58, viewed room 1701) does not match anything visible here. The room is identified from the chat transcript and the left-side room header: The Spicy Swordfish House (map id 1701), the current and viewed room.

**What is drawn**

- **Background:** a blurred 3D scene with stone arches and walls. A small minimap at top right is labelled "Grey Havens".
- **Dialog window:** centred, with the title "Equipment & inventory", a "Room (1)" tab at top right, and a close button.
- **Left, paper doll:** a grey silhouette with about a dozen empty or filled equipment slots (helmet, cloak, body armour, gauntlets, boots, rings, belt, and left and right hand panels). The right-hand panel shows a pick-like weapon and the left-hand panel shows a shield-like item.
- **Right, list:** tabs (Inventory (5), Keyring, Backpack (15), Sable pouch (0), Ground), a search box, filter dropdowns, Grid and Stacked buttons, and five rows: some grilled swordfish, an onion, a Dúnadan blade (flawless), a steel claymore (flawless), an imposing golden mantle (flawless).
- **Lower right:** a "Ground (0)" drop zone with a Maximize button.
- **Bottom of dialog:** a bug report field containing "the dialog sometimes zooms in on drag and drop", and item replies reading "You can't wear that on your body." and "State refreshed."
- **Bottom of screen:** the action bar and the chat transcript on the left.

**What looks wrong against the request**

- The request says the dialog zooms in during drag and drop. The screenshot shows the dialog at normal size, with no zoomed or enlarged state, and no drag in progress.
- The bug report text in the picture is the same wording as the request, so it was typed before capture rather than shown as a symptom.

Also seen: the paper doll's side panels are large outlined boxes that extend beyond the body silhouette, and the Ground (0) drop zone is empty.

**Likely pieces**

- The inventory dialog (not a room) is the subject. Room 1701, The Spicy Swordfish House, is only the current room. Confidence in the room link is low, since the request concerns the UI, not room geometry.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Drag an item in the inventory: the equipment figure keeps its size.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1780.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 87eac4041ff0 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 87eac4041ff0
- verdict: land
- check: equipment_doll_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-a.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: equipment_doll_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Retake 2026-12-31

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the figure keeps its size when a row is chosen and replies appear, but no picture shows a drag or a drop, which is what the words name
Missing view: room 1701, Equipment & inventory window at one window size, three pictures: before, while an item is dragged over the figure, and after the drop with a refusal reply; the figure must have the same size in all three
Capture plan: 56974c2ffbd5bd9745730e7094fcbfb6316deed66288bb5fdf61d5c6d41eb32d

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1780/a34a4d4545cdd5ba5211ba078ea94c6ce99716cea3301d42dbd53373e97f7c63-2026-12-31-1701-player.png
- <keep>/finds/after-pictures/MAPEDIT.1780/f36e386b2d420a127839ea7bcd411165914adbc9af3d6a6c5189c1499a9b7457-2026-12-31-1701-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1780/dc9b87005f26550c3aa500404273cc7f8b3537fa5b49dc3f8668f96dc3d72bd1-2026-12-31-1-before.png
- <keep>/finds/after-pictures/MAPEDIT.1780/c05b9c6c53adaf825e2efb38e5669fdaf3cb631c5ea1c9c41ef5a6cbb5891085-2026-12-31-2-row-chosen-and-messages.png
- <keep>/finds/after-pictures/MAPEDIT.1780/fccdce2dfaf50aa03a68e2a36bc0e1efd1c3a47dd2e0bff3796ebed9bfa8d315-2026-12-31-3-dragging-over-the-figure-2.png
- <keep>/finds/after-pictures/MAPEDIT.1780/8b283b02ea4751166d3bbb42bf242e81c5d446426dd8f8c3276b4b09dd0c0d8a-2026-12-31-3-dragging-over-the-figure-5.png
- <keep>/finds/after-pictures/MAPEDIT.1780/08f5f0a49419431359491571072369e5a74b6f724fe59217fa52bd9a96d0a941-2026-12-31-3-dragging-over-the-figure-8.png
- <keep>/finds/after-pictures/MAPEDIT.1780/c26231e29f53c2483c6fd5d50ade511a962e729fa24a2a28b2b6e7ddaa9853e9-2026-12-31-4-dropped-and-refused.png

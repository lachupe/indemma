---
id: "MAPEDIT.1611"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e212a1ce9adc9695698ec6a17cd10b8c"
requested_at: "2026-12-29T00:13:50Z"
reporter: "86c4c606"
verification: {"visual": "No blue square of ground north of 5944; the house stands where the request says."}
topic_plan: "self"
fast_check: "tests of the changed module"
deep_check: "landing gate and pictures after the bake"
landed: "2d52a76ea1d7 2026-12-30"
visual_proof: {"landed": "2d52a76ea1d7 2026-12-30", "scope": "e60ebac2e668ae94670255c255fcaf132b377d746dda0301587ad9c0f1d654e7", "cameras": ["5944|5130.47:20.91:705.54:203.9:25.5"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1611/3936ae225355507cede53a7a509fad9891ce0cdbef96f5aab80f98d11d8be517-2026-12-30-5944-player.png", "<keep>/finds/after-pictures/MAPEDIT.1611/306b26e3166b65185f6b1b56fcf164c510f349e8d2b2ceb3a27ea4bd99b4844d-2026-12-30-5944-up.png", "<keep>/finds/after-pictures/MAPEDIT.1611/0166bae3ade334f59ae091c7810e327db0ea667ce9a217f331a59d1d9b4b0979-2026-12-30-5944-overview.png"], "condition": "No blue square of ground north of 5944; the house stands where the request says.", "head": "595e56391ad38c7927d240093df0c8828e7e6869", "reason": "5944-player, 5944-overview: the blue square is gone, grass runs through; the house stands two west and two south of 5944, on 6164. A plank door left alone in the grass is filed on its own."}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "7c9c9544-631c-59f0-8b4a-404938212f80", "85466093-9a85-4a40-b4b0-d794dca78c4d", "Hardening", "House kit partner", "Ten map edits 1227", "hardening-swarm"]
review: {"reviewer": "fresh indemma-reviewer aff4eb5032755f767", "model": "opus", "day": "2026-12-30", "sha": "67464d597f4b", "verdict": "land", "check": ["foot_ground_owned_smoke", "named_house_lid_smoke"], "source": "storage/topics/mapfix-1230/review-1611-1768.md", "landed": "2d52a76ea1d7 2026-12-30", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# MAPEDIT.1611 — the ground is still fucked up, the house is not sitting where it should, like W W S S

## Request and captured context

```json
{
  "context": {
    "current_room": "5944",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5944"
  },
  "created_at": "2026-12-29T00:13:50Z",
  "description": "the ground is still fucked up, the house is not sitting where it should, like W W S S",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 257906,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 203.9,
      "looking_down_degrees": 25.5,
      "position": [
        5130.47,
        20.91,
        705.54
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "e212a1ce9adc9695698ec6a17cd10b8c",
  "rooms": [
    {
      "authored": {
        "centre": [
          346,
          -81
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
          346,
          -81,
          1.01052987575531
        ]
      },
      "key": "mume:13680431",
      "map_id": "5944",
      "mmapper_cell": [
        346,
        -81,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T00:13:56.305Z"
  }
}
```

## What the picture shows

**View:** The camera looks south-southwest (heading about 204°) and down about 25°, from high above and to the east of the room. The player stands on the cobbled road in the lower centre of the view, and the viewed room is Old East Road (map id 5944). The client's exits line reads north, east and west.

**What is drawn:**
- **Ground:** Most of the view is grass. A cobbled road runs diagonally from lower-left to right across the foreground, and the player stands on it. Dirt and yellow-green patches surround it.
- **Dark slab:** A flat, dark blue-grey rectangle with dashed light lines sits on the upper-centre of the view, north of the road and beyond the cobbles. It is not grass or road, and it has no visible edges or walls. Small objects (a bench-like shape, a small barrel or cart) sit on its far left edge.
- **House:** A two-storey timber-and-plaster house with a brown tiled roof stands on the north-west part of the dark slab. It appears to float slightly above the slab, not set into the ground.
- **Door:** A tall brown wooden door stands upright at the slab's near (south) edge, not attached to any wall.
- **Props and terrain:** A picket fence and a ploughed field with stacked hay lie to the west. Hedges and bushes line the road and east side. A dark standing figure with a lantern is near the player's position.
- **Labels:** "bushypath" floats in the upper right.
- **Minimap:** The top-right minimap shows the area; the "Caravanserai" labels are visible.

**What looks wrong against the request:**
- The house sits on the dark slab, not on the ground it should occupy. The request asks for it to move "W W S S" (guess: two steps west, then two south). I cannot confirm the target position from the picture.
- The dark slab covers the area where the road or grass should be, which matches the complaint that "the ground is still fucked up."
- The door stands upright, separate from the house.

**Also seen:** The dark slab looks like a misplaced ground tile with no edges, and the house seems to hover above it.

**Likely target:** Old East Road, id 5944. I am fairly sure about this, since it is the only captured room and it is the viewed room. I am less sure which pieces the request means. The house and the dark slab are the most likely subjects.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- No blue square of ground north of 5944; the house stands where the request says.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1611.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-29

Finished on fix/hk-caravanserai-1611@b6462f0520 but never handed over; not in integration/nonbake-1229g nor integration/bake-1229-1300. The Hardening session has it reviewed and joins it to its next client batch.

## Note 2026-12-29

Ground half reviewed LAND: fix/caravanserai-ground-1611-1229@15ad4862f2, joined in integration/reports-client-1230. House half: 'W W S S' from 5944 (346,-81) is 6164 (344,-83); being built for the next bake on mapedit/caravanserai-house-1611-1229.

## Independent review 2026-12-30 · 327227ec57af · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 327227ec57af
- verdict: land
- check: named_house_lid_smoke
- remaining: none
- source: <storage>/tmp/hardening/review-1611b.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Seen 2026-12-30

Main b144201cd4, pictures storage/rented/results/main-1230-054448-4067215/pics (cv-*). Good: no blue square of ground north of 5944; the house stands on the grass two west and two south of 5944. Not right: (1) a plank door leaf stands alone in the grass where the old house was, expected to be 6161's pinedoor to 6165 (caravanserai-house-report.md, 'loose leaf'; not traced in the data); it has to go or move to the house, which needs data and the next bake. (2) The house casts no shadow while trees beside it do; cause not looked into. Stays open for these two.

## Verification 2026-12-30: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1611/3936ae225355507cede53a7a509fad9891ce0cdbef96f5aab80f98d11d8be517-2026-12-30-5944-player.png
- <keep>/finds/after-pictures/MAPEDIT.1611/306b26e3166b65185f6b1b56fcf164c510f349e8d2b2ceb3a27ea4bd99b4844d-2026-12-30-5944-up.png
- <keep>/finds/after-pictures/MAPEDIT.1611/0166bae3ade334f59ae091c7810e327db0ea667ce9a217f331a59d1d9b4b0979-2026-12-30-5944-overview.png

## Independent review 2026-12-30 · 67464d597f4b · fresh indemma-reviewer aff4eb5032755f767

- reviewer: fresh indemma-reviewer aff4eb5032755f767
- model: opus
- day: 2026-12-30
- sha: 67464d597f4b
- verdict: land
- check: foot_ground_owned_smoke, named_house_lid_smoke
- source: storage/topics/mapfix-1230/review-1611-1768.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Note 2026-12-30

2026-12-30: the two remarks that kept this open have their own tickets: the loose door is FIX.2396 (fixed on fix/2389-found-doors-1230, not landed), the missing shadow is FIX.2399. The request itself, ground and place of the house, passed its pictures and a review of everything landed.

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.

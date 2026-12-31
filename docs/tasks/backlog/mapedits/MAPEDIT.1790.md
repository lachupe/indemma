---
id: "MAPEDIT.1790"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "574f02d22479a81cdf81d35b3c7d4a23"
requested_at: "2026-12-30T00:13:43Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Read hits, mana and moves on their bars at night: the numbers are easy to read", "visual": "Seen in the game: the numbers are easy to read"}
topic_plan: "self"
fast_check: "hud_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "307ca5c54e8c 2026-12-31"
landed_work: "3d085652f2cc"
visual_proof: {"landed": "307ca5c54e8c 2026-12-31", "scope": "13a9cce756ca3c45b434a94f1838dea7a0caeeed526f5d2153d16c4addde89d1", "cameras": ["108250|1422.18:13.34:854.73:25.6:24.9"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1790/de18284e982f7410a730e10f2c77068248b14dd015b10f127c04ff070feedb30-2026-12-31-108250-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1790/75a87a7dad21a773a79d7184dead496101a4181d5a38d4fdfb84731f678221af-2026-12-31-108250-player.png", "<keep>/finds/after-pictures/MAPEDIT.1790/682df42d21d198173b1f07f390c5bca41c1b6c186db509871bace5fc950b63fb-2026-12-31-fight-strip-full-hits.png", "<keep>/finds/after-pictures/MAPEDIT.1790/a571755a7283060498b530794de518a053f4b745d445f90f48bd3fa25633746a-2026-12-31-fight-strip-half-hits.png", "<keep>/finds/after-pictures/MAPEDIT.1790/61d81554d2502cd6da2617d3723c1a683cbdb2616123b00b55bdeb55553ee886-2026-12-31-fight-strip-low-hits-a-friend-tanks-log-open.png"], "condition": "Seen in the game: the numbers are easy to read", "head": "2081f0838bebe5462b09e41f7d1f18cd788ba0b0", "reason": "yes: in the fight strip the hits number now stands left of the bar, light on the dark strip, no longer pale on the pale bar: 394 (fight-strip-full-hits), 212 (fight-strip-half-hits), 89 (fight-strip-low-hits-a-friend-tanks-log-open), each read at once at normal size. At the top left 394/394, 212/394 and 89/394 stand on a dark plate and are clear too. The strip no longer shows the maximum; the top left does. Test map with made-up data, not room 108250."}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, ab6bdc2a)", "day": "2026-12-31", "sha": "3d085652f2cc", "verdict": "land", "check": ["fight_prompt_smoke"], "source": "storage/topics/hardening-1230/review-1790.md", "landed": "307ca5c54e8c 2026-12-31", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
closed: "2026-12-31"
---

# MAPEDIT.1790 — the HP number is not very recognisable

## Request and captured context

```json
{
  "context": {
    "current_room": "108250",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108250"
  },
  "created_at": "2026-12-30T00:13:43Z",
  "description": "the HP number is not very recognisable",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 204098,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 25.6,
      "looking_down_degrees": 24.9,
      "position": [
        1422.18,
        13.34,
        854.73
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "574f02d22479a81cdf81d35b3c7d4a23",
  "rooms": [
    {
      "authored": {
        "centre": [
          115,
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
          115,
          -88,
          1.8333899974823
        ]
      },
      "key": "mume:5070282",
      "map_id": "108250",
      "mmapper_cell": [
        115,
        -88,
        0
      ],
      "name": "At the Foot of the Scarp"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:13:49.143Z"
  }
}
```

## What the picture shows

**1. View:** The camera sits above and behind the player's position, looking down at about 25° and heading about 26° (roughly north-north-east, slightly east of north). The field of view is 40°. The viewed room is "At the Foot of the Scarp" (map id 108250), the room the player stands in. The player's character is in the lower centre, fighting a grey wolf.

**2. What is drawn:**
- **Ground:** Grassy green terrain across the whole view, with tall grass blades.
- **North/far side:** Tan and grey rock outcrops and cliffs along the top, and a grey-green slope rising at the back. Dark pine trees on the right, far side.
- **Centre:** The grey wolf, with a floating "Grey wolf / Wounded" label and a red-and-black health bar above it. Floating combat text ("Miss", "Grey wolf") sits between the wolf and the camera.
- **South/near side:** A flat dark-brown rectangular slab on the left, with a large "E" label and a "path" marker on the ground near it. Its nature (sign, door, or exit marker) is unclear.
- **Overlay HUD:** The HP readout is the part in question. Top-left shows "394/394" in small text over the green HP bar, with a second bar at "148/148". The bottom combat bar shows "394/394" over a green segment. The numbers are small, low-contrast against the bright bar fill, and sit across segment dividers.

**3. What looks wrong against the request:** The request says the HP number is hard to recognise. In the top-left status panel (around x 270–330, y 45), "394/394" is small light text on a light green bar, so it blends in. The same applies to "148/148" (y 89) and the "394/394" in the bottom bar (x 830, y 1084). The text should be larger, or have a dark backing or outline, so it reads clearly against the bar fill.

**Also seen:** The brown slab with the "E" label and "path" marker looks like a flat floating or ground-level piece with no clear exit meaning. The "path" labels are small text in the 3D view.

**4. Likely target:** The request most likely points at the HP readout in the top-left status panel of the client UI, not at a room or map piece. Confidence is high for the HP text. The room involved is 108250, "At the Foot of the Scarp". No other rooms are in the context.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Read hits, mana and moves on their bars at night: the numbers are easy to read.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1790.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 1ada1afa6cc2 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 1ada1afa6cc2
- verdict: land
- check: unit_frame_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-b.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: unit_frame_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Retake 2026-12-31

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the numbers on the top left bars are clear (full, low), but the hits number that is hard to read in the player's picture is 394/394 over light green in the fight strip at the bottom centre, and no picture shows that strip; full moves (148/148 over green) are not shown either
Missing view: room 108250 in a fight with HUD on: the fight strip at the bottom centre (Flee, own hits, enemy) with full hits, and the top left bars with full hits and full moves
Capture plan: 2d28b9751cb219a5040b412f7d0ed6cfb5d41e13adb879a30b247a8dd44e14cf

## Verification 2026-12-31: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: in the fight strip the number is still pale text straight on the pale bar. Enlarged, 394/394 on light green looks the same as in the player's picture (fight-strip-full-hits), and at half hits the 212 on pale yellow is hard to read, only /394 on black is clear (fight-strip-half-hits). The bars at the top left, on dark plates, are clear

Look at: the fight strip above the action buttons at full and half hits, with the number standing clearly off the bar's colour

Pictures:
- <storage>/topics/hardening-1230/verify/batch3/MAPEDIT.1790/108250-player.png
- <storage>/topics/hardening-1230/verify/batch3/MAPEDIT.1790/108250-overview.png
- <storage>/topics/hardening-1230/verify/batch3/MAPEDIT.1790/fight-strip-full-hits.png
- <storage>/topics/hardening-1230/verify/batch3/MAPEDIT.1790/fight-strip-half-hits.png

## Independent review 2026-12-31 · 3d085652f2cc · indemma-reviewer (fresh, ab6bdc2a)

- reviewer: indemma-reviewer (fresh, ab6bdc2a)
- day: 2026-12-31
- sha: 3d085652f2cc
- verdict: land
- check: fight_prompt_smoke
- source: storage/topics/hardening-1230/review-1790.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1790/de18284e982f7410a730e10f2c77068248b14dd015b10f127c04ff070feedb30-2026-12-31-108250-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1790/75a87a7dad21a773a79d7184dead496101a4181d5a38d4fdfb84731f678221af-2026-12-31-108250-player.png
- <keep>/finds/after-pictures/MAPEDIT.1790/682df42d21d198173b1f07f390c5bca41c1b6c186db509871bace5fc950b63fb-2026-12-31-fight-strip-full-hits.png
- <keep>/finds/after-pictures/MAPEDIT.1790/a571755a7283060498b530794de518a053f4b745d445f90f48bd3fa25633746a-2026-12-31-fight-strip-half-hits.png
- <keep>/finds/after-pictures/MAPEDIT.1790/61d81554d2502cd6da2617d3723c1a683cbdb2616123b00b55bdeb55553ee886-2026-12-31-fight-strip-low-hits-a-friend-tanks-log-open.png

## Independent review 2026-12-31 · 3d085652f2cc · indemma-reviewer (fresh, ab6bdc2a)

- reviewer: indemma-reviewer (fresh, ab6bdc2a)
- day: 2026-12-31
- sha: 3d085652f2cc
- verdict: land
- check: fight_prompt_smoke
- remaining: none
- source: storage/topics/hardening-1230/review-1790.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-31 · 3d085652f2cc · indemma-reviewer (fresh, ab6bdc2a)

- reviewer: indemma-reviewer (fresh, ab6bdc2a)
- day: 2026-12-31
- sha: 3d085652f2cc
- verdict: land
- check: fight_prompt_smoke
- source: storage/topics/hardening-1230/review-1790.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

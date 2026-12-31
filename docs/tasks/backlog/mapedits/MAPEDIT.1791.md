---
id: "MAPEDIT.1791"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3bd57a7073ef63fab3e354ed7769a634"
requested_at: "2026-12-30T00:14:27Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "A bash misses or is avoided: the basher staggers and stays on their feet", "visual": "Seen in the game: the basher staggers and stays on their feet"}
topic_plan: "self"
fast_check: "combat_timing_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "dc74821fe059 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["combat_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "dc74821fe059 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "dc74821fe059 2026-12-30", "scope": "30977fb12875e5491cf5db18b69688a0e4b902209359ab6aff5639d494ba0847", "cameras": ["108250|1420.3:9.8:851.22:55:10.9"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1791/7781491a0c4430cbefa720962053616dba359450e807e7374bcf09f95012cba5-2026-12-31-side-0-before.png", "<keep>/finds/after-pictures/MAPEDIT.1791/8b62068b3667273fc96abdaedbd9b97960ce7ff89473c10f7f4c53a3d3f02c2b-2026-12-31-side-1-after.png", "<keep>/finds/after-pictures/MAPEDIT.1791/12a9d4989838e2a2f997097a33b4ba1188b698afb9455d37464cd0850fe30619-2026-12-31-side-2-after.png", "<keep>/finds/after-pictures/MAPEDIT.1791/bd781f6e337910f345ef59121cf81fb0baba4224a2192ffbd5e4f8bfe0caaa5f-2026-12-31-side-3-after.png", "<keep>/finds/after-pictures/MAPEDIT.1791/f5fec5d39584d189575f39936e4f63a27cf7cf1290269d4025b21ae279c51aa4-2026-12-31-side-4-after.png", "<keep>/finds/after-pictures/MAPEDIT.1791/1b98255b72786ca9f9b578139a770703ccb2e6bb9efd6b29e8b559a67ca388bc-2026-12-31-side-5-after.png", "<keep>/finds/after-pictures/MAPEDIT.1791/6e76f02bb4bf9eb8a34e0b41c7f080097ffdf8ae3d3ca0ad186e888ffc8c612f-2026-12-31-side-6-after.png", "<keep>/finds/after-pictures/MAPEDIT.1791/e8c2f761b19546c5e0e49a2acf361863ffbb0e297b369b054abbaae4b1f7066f-2026-12-31-side-7-after.png", "<keep>/finds/after-pictures/MAPEDIT.1791/bdbae1a76d14a945e5f9b6906cf371e8ac9f3fc989e5bbb4ef3134ccf515c3d1-2026-12-31-side-8-after.png", "<keep>/finds/after-pictures/MAPEDIT.1791/200e30309f29e421e68fa21fd5ee2c7beef1b89d3f1a6b7e5e69ce017cbef1e7-2026-12-31-108250-player.png", "<keep>/finds/after-pictures/MAPEDIT.1791/e0e3194c59a65862c2a84e26ee71f85d340c05485cf406bc59e7d168b487c4f0-2026-12-31-108250-overview.png"], "condition": "Seen in the game: the basher staggers and stays on their feet", "head": "8ddb2da2a6d9059837cbe8b369ac65f8af9fcf5b", "reason": "both asks, in a test field with a scripted 'bash avoided' message, not a live fight. The eight pictures cover roughly the first two seconds after the bash. The room pictures (108250-player, 108250-overview) show only the place, no bash, and prove nothing for or against"}
closed: "2026-12-31"
---

# MAPEDIT.1791 — failing bash should not throw you on the ground. It is about loosing balance, not falling and sittin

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
  "created_at": "2026-12-30T00:14:27Z",
  "description": "failing bash should not throw you on the ground. It is about loosing balance, not falling and sitting.",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 215294,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 55,
      "looking_down_degrees": 10.9,
      "position": [
        1420.3,
        9.8,
        851.22
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "3bd57a7073ef63fab3e354ed7769a634",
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
    "received_at": "2026-12-30T00:14:34.014Z"
  }
}
```

## What the picture shows

**View:** The camera stands behind the player's character at display position (1420, 10, 851) and looks northeast-ish (heading 55°, between north and east), tilted about 11° down at 40° field of view. The player stands in At the Foot of the Scarp (map id 108250), which is both the current and viewed room. The on-screen compass shows E at left and W at right.

**What is drawn:**
- Ground: open meadow of green grass with tall yellow-tipped blades across the whole view.
- Far background: rocky cliff top-left, pine trees centre and top, distant rocky ridge at top right.
- Props: a grey-green bush at upper left; a dark brown rectangular slab at left (wall or board, unclear); pale grey stone slabs at bottom left and bottom centre, probably path or edging.
- Figures: the player's character, seen from behind and upright, holding a shield and weapon. A grey wolf corpse is labelled "corpse of Grey wolf" in the middle distance, with a small grey carcass near the player's right hand.
- Labels: "path" with a cyan ring at bottom centre (exit or path marker); "target: —" and "door: u · path" in the bottom-right HUD.
- Open dialog: a "bug report" box reading "It is about loosing balance, not falling and sitting."
- Transcript panel: "As a grey wolf avoids your bash, you topple over and lose your balance."; the status panel shows "standing".

**What looks wrong against the request:**
- The 3D character is drawn upright and the status says "standing", so the picture does not show a fall or sit pose. The complaint is about the game message and balance state, not the model.
- The transcript message itself says "topple over", which matches the reported problem wording. The bug report spells "loosing"; the correct spelling is "losing".
- Also seen: the dark brown slab at left and the pale grey slabs at the bottom are unlabelled and may be stray pieces; I cannot confirm they are broken.

**Likely target:** At the Foot of the Scarp (map id 108250), where the failed bash happened. Confidence is high, since it is the only captured room and the viewed room. The relevant piece is the bash-failure message and balance handling, not a map geometry issue; the map itself is not the problem here.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- A bash misses or is avoided: the basher staggers and stays on their feet.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1791.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 1ada1afa6cc2 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 1ada1afa6cc2
- verdict: land
- check: combat_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-b.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: combat_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Retake 2026-12-31

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the basher's body is not in any of the four pictures, only shadows on the ground, so staggering on the feet or falling cannot be told
Missing view: room 108250 or the fight studio, eye height from the side, 3 to 4 moments right after a failed bash: the basher's whole body with the feet on the ground
Capture plan: 5dfa414582278a8842cb142f72edd524e62ba72720dde614e67ab84705b753a1

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1791/7781491a0c4430cbefa720962053616dba359450e807e7374bcf09f95012cba5-2026-12-31-side-0-before.png
- <keep>/finds/after-pictures/MAPEDIT.1791/8b62068b3667273fc96abdaedbd9b97960ce7ff89473c10f7f4c53a3d3f02c2b-2026-12-31-side-1-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/12a9d4989838e2a2f997097a33b4ba1188b698afb9455d37464cd0850fe30619-2026-12-31-side-2-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/bd781f6e337910f345ef59121cf81fb0baba4224a2192ffbd5e4f8bfe0caaa5f-2026-12-31-side-3-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/f5fec5d39584d189575f39936e4f63a27cf7cf1290269d4025b21ae279c51aa4-2026-12-31-side-4-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/1b98255b72786ca9f9b578139a770703ccb2e6bb9efd6b29e8b559a67ca388bc-2026-12-31-side-5-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/6e76f02bb4bf9eb8a34e0b41c7f080097ffdf8ae3d3ca0ad186e888ffc8c612f-2026-12-31-side-6-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/e8c2f761b19546c5e0e49a2acf361863ffbb0e297b369b054abbaae4b1f7066f-2026-12-31-side-7-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/bdbae1a76d14a945e5f9b6906cf371e8ac9f3fc989e5bbb4ef3134ccf515c3d1-2026-12-31-side-8-after.png

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1791/7781491a0c4430cbefa720962053616dba359450e807e7374bcf09f95012cba5-2026-12-31-side-0-before.png
- <keep>/finds/after-pictures/MAPEDIT.1791/8b62068b3667273fc96abdaedbd9b97960ce7ff89473c10f7f4c53a3d3f02c2b-2026-12-31-side-1-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/12a9d4989838e2a2f997097a33b4ba1188b698afb9455d37464cd0850fe30619-2026-12-31-side-2-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/bd781f6e337910f345ef59121cf81fb0baba4224a2192ffbd5e4f8bfe0caaa5f-2026-12-31-side-3-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/f5fec5d39584d189575f39936e4f63a27cf7cf1290269d4025b21ae279c51aa4-2026-12-31-side-4-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/1b98255b72786ca9f9b578139a770703ccb2e6bb9efd6b29e8b559a67ca388bc-2026-12-31-side-5-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/6e76f02bb4bf9eb8a34e0b41c7f080097ffdf8ae3d3ca0ad186e888ffc8c612f-2026-12-31-side-6-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/e8c2f761b19546c5e0e49a2acf361863ffbb0e297b369b054abbaae4b1f7066f-2026-12-31-side-7-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/bdbae1a76d14a945e5f9b6906cf371e8ac9f3fc989e5bbb4ef3134ccf515c3d1-2026-12-31-side-8-after.png
- <keep>/finds/after-pictures/MAPEDIT.1791/200e30309f29e421e68fa21fd5ee2c7beef1b89d3f1a6b7e5e69ce017cbef1e7-2026-12-31-108250-player.png
- <keep>/finds/after-pictures/MAPEDIT.1791/e0e3194c59a65862c2a84e26ee71f85d340c05485cf406bc59e7d168b487c4f0-2026-12-31-108250-overview.png

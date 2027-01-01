---
id: "MAPEDIT.1788"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "66e230abad113b12aab495f79296d867"
requested_at: "2026-12-30T00:12:18Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Cast shield, one backfire and one success: the landing sounds once, only when it lands", "visual": "Seen in the game: the landing sounds once, only when it lands"}
topic_plan: "self"
fast_check: "spell_sounds_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "b83478e73953 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["spell_sounds_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "b83478e73953 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# MAPEDIT.1788 — I casted shield, backfired once, landed once. The landing sound happened twice

## Request and captured context

```json
{
  "context": {
    "current_room": "1978",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1978"
  },
  "created_at": "2026-12-30T00:12:18Z",
  "description": "I casted shield, backfired once, landed once. The landing sound happened twice",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 130308,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 91.2,
      "looking_down_degrees": 21.8,
      "position": [
        1312.03,
        12.26,
        847.72
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "66e230abad113b12aab495f79296d867",
  "rooms": [
    {
      "authored": {
        "centre": [
          109,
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
          109,
          -88,
          1.39011549949646
        ]
      },
      "key": "mume:8933767",
      "map_id": "1978",
      "mmapper_cell": [
        109,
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
    "received_at": "2026-12-30T00:12:25.018Z"
  }
}
```

## What the picture shows

**View:** The camera stands above and behind the player, looking east (heading 91°, so north is to the left of the view and south to the right). It is tilted down about 22° and sits at a moderate height. The viewed room is Quiet Fields (map id 1978), which is also the current room. The player, Agronom, stands near the centre of the view.

**What is drawn:**
- **Ground:** open, flat, green grass with darker patches and scattered low shrubs and tufts. No walls, doors, stairs, water or cliffs are visible.
- **Props and figures:** the player's character with a cyan selection ring under its feet, a fallen deer corpse labelled "corpse of fallow deer" to the left of the player, a fallen log at the far left, and a few trees along the left and top-left edge.
- **Distance:** low hills and rounded mounds on the horizon, with a few pale grey mist wisps to the right.
- **Floating marks:** a yellow "S" floats on the grass below and right of the player. It is likely a south exit marker, but this is a guess.
- **UI overlays:** the minimap sits top right, the chat log bottom left, and a "bug report" text box in the centre-bottom with the typed text "…landed once. The landing sound happened twice".

**What looks wrong against the request:** Nothing in the room geometry relates to the request. The request is about a spell backfiring and a sound happening twice, not about the map. The chat log does show "Your spell backfired! You feel exhausted." and nothing about a landing, so the backfire is visible but the second landing sound is not shown. No map change is evidently needed.

**Also seen:** a dark shadow patch on the grass near the top centre, and the faint grey mist wisps on the right. Neither is clearly a map defect.

**Likely target:** The request most likely concerns the client's sound or message handling, not any captured room. Quiet Fields (1978) is the only room captured, and I am fairly sure of that match, but I am not confident any piece of it is the subject of the request.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Cast shield, one backfire and one success: the landing sounds once, only when it lands.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1788.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 1ada1afa6cc2 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 1ada1afa6cc2
- verdict: land
- check: spell_sounds_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-b.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: spell_sounds_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.

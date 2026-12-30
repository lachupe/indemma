---
id: "MAPEDIT.1781"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "67c23aa10ebe24720fc6e2bd84e5b7d1"
requested_at: "2026-12-30T00:03:52Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "A person stands in a room with loot: the person is not listed as loot", "visual": "Seen in the game: the person is not listed as loot"}
topic_plan: "self"
fast_check: "loot_dialog_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "0735d6aa66cf 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["fixture_verbs_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "0735d6aa66cf 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "0735d6aa66cf 2026-12-30", "scope": "a5afe23a711c6433c4124d0080e53c8c759fa8c228dceac5de3dcd5b0e28bd40", "cameras": ["1607|328.31:7.7:812.43:114.9:39.5"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1781/9a5b0f995d0e14fd4baf6fe93f99a8619079d58659a972b606471ee85d9f77dc-2026-12-31-1607-player.png", "<keep>/finds/after-pictures/MAPEDIT.1781/9e21cea25727fc13d7942f848059f0f728513bd64b08c3e6f11f7b350ed3a5ef-2026-12-31-1607-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1781/c9df4662522e07f17ced590fd198c04d1052c4bdbb00c55a1baf9f34ecac7b72-2026-12-31-loot-window.png", "<keep>/finds/after-pictures/MAPEDIT.1781/b21c5fc0868efd412477c152970e725229c19c8be54b7e0f4256d49d24c40307-2026-12-31-room-with-person.png"], "condition": "Seen in the game: the person is not listed as loot", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "yes: the room's lines name a gatekeeper and a short sword, and 'On the ground' lists only the short sword, 'Grab all 1' (loot-window.png); no loot parcel stands for the person in room-with-person.png"}
closed: "2026-12-31"
---

# MAPEDIT.1781 — this is not loot!

## Request and captured context

```json
{
  "context": {
    "current_room": "1607",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1607"
  },
  "created_at": "2026-12-30T00:03:52Z",
  "description": "this is not loot!",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 108760,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 114.9,
      "looking_down_degrees": 39.5,
      "position": [
        328.31,
        7.7,
        812.43
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "67c23aa10ebe24720fc6e2bd84e5b7d1",
  "rooms": [
    {
      "authored": {
        "centre": [
          47,
          -86
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          47,
          -86,
          0
        ]
      },
      "key": "mume:10673363",
      "map_id": "1607",
      "mmapper_cell": [
        47,
        -86,
        0
      ],
      "name": "Inside the Grey Havens"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:03:59.129Z"
  }
}
```

## What the picture shows

**View**
The camera stands behind and above the player, looking east-southeast (heading about 115°, north is 0°) and tilted down about 40°. It is a close third-person view of the player "Agronom" standing in room 1607, "Inside the Grey Havens". The room is also the viewed room.

**What is drawn**
- **Ground:** a wide, flat floor of warm brown-grey stone with a pebbled texture, lit warmly from the front (night).
- **Player:** a figure in a dark brown cloak, standing centre-screen on a cyan selection ring.
- **Floating parcel:** a small tan parcel icon hovers above and in front of the figure, at about head height of a second figure, near the upper-centre of the picture.
- **Dark square tile:** a dark brown square sits just above the player's head, like a label or marker.
- **Left side:** grey stone wall and a low pale block or bench in the upper left, partly blurred.
- **Overlay UI:** an "On the ground" panel lists "One of the strong town gatekeepers is standing here", with a parcel icon. A small "Took map." message is also shown. A bug-report box reads "this is not loot!".
- **Minimap (top right):** the local map with the room marked; not part of the 3D room.

**What looks wrong against the request**
- The parcel icon is shown as an item on the ground, and the ground panel files the guard under "Miscellany". The request says this is not loot. The guard is a town gatekeeper (an NPC standing at his post), so it should not be listed or shown as loot. Nothing in the picture suggests what the replacement should be; the request does not say.
- The "Took map." message suggests the parcel was a map item picked up, so the parcel should probably not be treated as loot either.

Also seen:
- The dark square above the head and the cyan ring at the feet look like UI markers rather than scene pieces.
- The left wall and bench are soft and partly out of focus.

**Likely target**
Room 1607, "Inside the Grey Havens" (map id 1607). Confidence is high that the request concerns the parcel/gatekeeper loot entry in this room. Confidence in the exact cause is moderate.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- A person stands in a room with loot: the person is not listed as loot.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1781.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 87eac4041ff0 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 87eac4041ff0
- verdict: land
- check: fixture_verbs_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-a.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: fixture_verbs_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1781/9a5b0f995d0e14fd4baf6fe93f99a8619079d58659a972b606471ee85d9f77dc-2026-12-31-1607-player.png
- <keep>/finds/after-pictures/MAPEDIT.1781/9e21cea25727fc13d7942f848059f0f728513bd64b08c3e6f11f7b350ed3a5ef-2026-12-31-1607-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1781/c9df4662522e07f17ced590fd198c04d1052c4bdbb00c55a1baf9f34ecac7b72-2026-12-31-loot-window.png
- <keep>/finds/after-pictures/MAPEDIT.1781/b21c5fc0868efd412477c152970e725229c19c8be54b7e0f4256d49d24c40307-2026-12-31-room-with-person.png

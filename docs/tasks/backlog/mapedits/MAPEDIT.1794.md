---
id: "MAPEDIT.1794"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cff683555967c23a0b7c2104c96f9c0a"
requested_at: "2026-12-30T00:18:36Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Kill something and click its corpse without looking, in every view: the card opens and stays; no large ring", "visual": "Seen in the game: the card opens and stays; no large ring"}
topic_plan: "self"
fast_check: "click_views_smoke containers_smoke"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
landed: "c4cc6084730a 2026-12-31"
landed_work: "fa8e860b8dd5"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-31", "sha": "fa8e860b8dd5", "verdict": "land", "check": ["room_contents_smoke", "containers_smoke"], "source": "storage/topics/hardening-1230/review-1794.md", "held_by": ["indemma-reviewer (fresh, landed state)"], "answers": "the click sends no examine any more and opens the card; a container resend keeps the corpse; same reviewer read fa8e860b8d and says land", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "c4cc6084730a 2026-12-31"}
stage: "shots"
stage_note: "landed 2026-12-31; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 Kill something and click its corpse without looking, in every view: the card opens and stays; no large ring"
---

# MAPEDIT.1794 — could not click on the corpse until i looked in the room. The yellow marker is also not really requi

## Request and captured context

```json
{
  "context": {
    "current_room": "2051",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2051"
  },
  "created_at": "2026-12-30T00:18:36Z",
  "description": "could not click on the corpse until i looked in the room. The yellow marker is also not really required, i think. Too big, too noticable",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 137220,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 197,
      "looking_down_degrees": 37.8,
      "position": [
        1462.22,
        22,
        837.45
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "cff683555967c23a0b7c2104c96f9c0a",
  "rooms": [
    {
      "authored": {
        "centre": [
          117,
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
          117,
          -88,
          2.79381799697876
        ]
      },
      "key": "mume:5335815",
      "map_id": "2051",
      "mmapper_cell": [
        117,
        -88,
        0
      ],
      "name": "Far Downs"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:18:42.536Z"
  }
}
```

## What the picture shows

**View**

The camera looks from the south-southwest side of the room at heading 197° (roughly south, slightly west), tilted down about 38°, at height 22 with a 40° field of view. The viewed room is Far Downs (map id 2051), which is also the current room. The player, Agronom, stands in it near the centre-bottom of the view.

**What is drawn**

- **Ground:** open grassland in olive-green, with tufts of tall grass, mostly in the upper half of the view. No walls, doors, stairs, water or cliffs are visible.
- **Rocks:** dark brown boulders scattered on the grass: one upper-left, one upper-centre, one far left edge, and one large one at the bottom-left.
- **Figures:** Agronom, a bearded armoured figure, stands centre-left of the view inside a cyan ring, which marks the player.
- **Corpse:** a wild bull corpse lies on its back, right of the player and nearer the viewer, with its legs up.
- **Marker:** a large orange ring surrounds the corpse and its footprint covers much of the lower-right of the view. A floating label "corpse of wild bull" sits above it.
- **Other overlays:** a yellow "A" floats on the grass at lower-left. A bug-report box covers the lower-centre and contains the player's draft text.
- **Minimap:** top-right, showing the wider map; it is not part of the room.

**What looks wrong against the request**

- **Orange corpse ring (lower-right, around the bull):** the request says it is too big and too noticeable and not really required. It should be removed, or shrunk to a small unobtrusive mark, leaving the corpse itself to be clickable.
- **Corpse label above the ring:** it is tied to the same marker and should go with it.

Also seen:
- The yellow "A" at lower-left is an unexplained floating glyph.
- The bug-report box overlaps the corpse area.

**Likely target**

Far Downs, map id 2051 (high confidence). The corpse of the wild bull is the object the request points at, and the orange ring is the marker it asks to remove.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Kill something and click its corpse without looking, in every view: the card opens and stays; no large ring.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1794.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 87eac4041ff0 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 87eac4041ff0
- verdict: land
- check: containers_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-a.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: hold
- check: containers_smoke
- remaining: A click on a fresh corpse before the room is listed again sends "examine corpse"; no card opens.
- source: storage/topics/hardening-1230/verify/review-landed.md
- holders: indemma-reviewer (fresh, landed state)
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Decision 2026-12-30

The user, 2026-12-30, asked whether a click on a fresh corpse should examine it or open the card: "Why do we even care about fresh and non-fresh corpse? Corpses should be the same. Someone died - he fell down in animation and lies on the group. This is the corpse. Until it decays. We enter the room, there is a corpse of a X. Take model of X, lay it down (render already on the ground, i mean) This solves the whole issue with corpses." So: one kind of corpse. It is a thing of the room from the moment of death (card, click, hover, Ground tab, label as any other); no second path for a body the room has not listed.

## Follow-up 2026-12-30

FEAT.923: the corpse goes at MUME's own line "slowly decays into dust".

## Independent review 2026-12-31 · fa8e860b8dd5 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-31
- sha: fa8e860b8dd5
- verdict: land
- check: room_contents_smoke, containers_smoke
- source: storage/topics/hardening-1230/review-1794.md
- held_by: indemma-reviewer (fresh, landed state)
- answers: the click sends no examine any more and opens the card; a container resend keeps the corpse; same reviewer read fa8e860b8d and says land
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

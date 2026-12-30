---
id: "MAPEDIT.1792"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1bbbb065e118f914e1635cade6f8bdb2"
requested_at: "2026-12-30T00:16:04Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Thirsty or hungry with a skin or food carried: a quick button offers to drink or eat", "visual": "Seen in the game: a quick button offers to drink or eat"}
topic_plan: "self"
fast_check: "inventory_actions_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "095ae7583bc9 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["quick_strip_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "095ae7583bc9 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "095ae7583bc9 2026-12-30", "scope": "8bd1220fface27ac934ed7ac9bd2adc14f5a0a10356c430d7ee4a0e64829011b", "cameras": ["2051|1471.84:18.68:849.61:277.2:22.1"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1792/e15a25ce1a671eb9d54ad6718f17aaa543267f20da134fc5a461218155a10b52-2026-12-31-2051-player.png", "<keep>/finds/after-pictures/MAPEDIT.1792/0f0f3c7c78313073b37efea106fae0df9ccf1d15fff5be8e76c6ceaf5a60acd1-2026-12-31-2051-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1792/e3cad5e56c1d438bbcf945d9155faa8338f33344ae9e39e6dda7563e15ae4193-2026-12-31-thirsty-offer.png"], "condition": "Seen in the game: a quick button offers to drink or eat", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "yes: while 'Thirsty' shows at the lower right, a quick button 'Alt+1 - Drink - skin' stands above the hotkeys (thirsty-offer)"}
closed: "2026-12-31"
---

# MAPEDIT.1792 — add quici action, if you are thirsy - drink container, usualy skin, we know this from inventory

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
  "created_at": "2026-12-30T00:16:04Z",
  "description": "add quici action, if you are thirsy - drink container, usualy skin, we know this from inventory",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 159714,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 277.2,
      "looking_down_degrees": 22.1,
      "position": [
        1471.84,
        18.68,
        849.61
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "1bbbb065e118f914e1635cade6f8bdb2",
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
    "received_at": "2026-12-30T00:16:11.485Z"
  }
}
```

## What the picture shows

**1. View:** The camera looks west (heading 277°, so slightly north of west), tilted about 22° down, at height about 19 with a 40° field of view. The viewed and current room is Far Downs (map id 2051). The player, Agronom, stands on open grass in this room, in the centre of the view.

**2. What is drawn:**
- **Ground:** open green grass with tufts, lighter in the foreground and darker toward the back. Several dark grey boulders lie around the field: one at bottom-left, one at middle-right, one at bottom-right.
- **Centre:** the player's character stands with a shield and axe, beside a brown bull corpse. A floating label reads "corpse of Wild bull". A cyan ring sits under the player's feet. A faint "S" glyph is on the ground in the lower centre.
- **Left and far left:** a tall grey rock cliff with a stepped path carved up its face. Conifers stand at its base.
- **Right and far right:** a stone wall runs along a rise. A wooden building with an orange-brown roof sits at the upper right. Trees stand on the right side, including a large dark tree near the right edge.
- **Screen overlay (HUD):** a minimap at top right with labels "Greenholm" and "Inn of the Seven Stars". The status shows "Thirsty" beside the bottom-right icons. The bug-report field holds typed text ("...ntainer, usualy skin, we know this from inventory"). The bottom action bar shows Kill, Bash, Open, Close, Unlock, Lock, Flee, and an empty slot at its right end.

**3. What looks wrong against the request:**
- The request asks for a quick action to drink a container when thirsty. The action bar has no drink button. The empty slot at the far right of the bar (just after Flee, before the bar edge) is where such an action would fit.
- The "Thirsty" status is shown on screen, which fits the request's trigger condition.
- Also seen: the bug-report text field is half-typed and contains the request's wording, so the typed text may not match the request exactly. The corpse label floats above the grass rather than resting on it.

**4. Likely target:** Far Downs, map id 2051, the viewed room. I am fairly sure about this, since it is the only captured room. The relevant piece is the bottom action bar and its empty slot, plus the "Thirsty" status indicator (medium confidence on the exact slot to use).

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Thirsty or hungry with a skin or food carried: a quick button offers to drink or eat.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1792.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 87eac4041ff0 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 87eac4041ff0
- verdict: land
- check: quick_strip_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-a.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: quick_strip_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1792/e15a25ce1a671eb9d54ad6718f17aaa543267f20da134fc5a461218155a10b52-2026-12-31-2051-player.png
- <keep>/finds/after-pictures/MAPEDIT.1792/0f0f3c7c78313073b37efea106fae0df9ccf1d15fff5be8e76c6ceaf5a60acd1-2026-12-31-2051-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1792/e3cad5e56c1d438bbcf945d9155faa8338f33344ae9e39e6dda7563e15ae4193-2026-12-31-thirsty-offer.png

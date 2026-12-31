---
id: "MAPEDIT.1784"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "654afa671751f36eaa9939ff96f18166"
requested_at: "2026-12-30T00:07:54Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Click a thing on the Ground tab: it is picked up, as by a click in the world", "visual": "Seen in the game: it is picked up, as by a click in the world"}
topic_plan: "self"
fast_check: "loot_dialog_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "8b71ac1ace38 2026-12-31"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, ab6bdc2a)", "day": "2026-12-31", "sha": "51e29bbe18b3", "verdict": "land", "check": ["inventory_actions_smoke", "loot_dialog_smoke"], "source": "storage/topics/hardening-1230/review-1784.md", "landed": "8b71ac1ace38 2026-12-31", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
stage: "shots"
stage_note: "Missing to close: the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 Click a thing on the Ground tab: it is picked up, as by a click in the world"
---

# MAPEDIT.1784 — clickin here should try to LOOT

## Request and captured context

```json
{
  "context": {
    "current_room": "1482",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1482"
  },
  "created_at": "2026-12-30T00:07:54Z",
  "description": "clickin here should try to LOOT",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 115006,
    "camera": {
      "fov_degrees": 72,
      "heading_degrees": 200.7,
      "looking_down_degrees": 21.1,
      "position": [
        1040,
        8.73,
        797
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "654afa671751f36eaa9939ff96f18166",
  "rooms": [
    {
      "authored": {
        "centre": [
          91,
          -85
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
          91,
          -85,
          1.55952787399292
        ]
      },
      "key": "mume:11568071",
      "map_id": "1482",
      "mmapper_cell": [
        91,
        -85,
        0
      ],
      "name": "Vegetable Garden"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-30T00:08:01.257Z"
  }
}
```

## What the picture shows

**View:** The camera sits at height about 8.7 with a 72° field of view, heading about 201° (roughly south-southwest, slightly west of south), tilted down about 21°. It looks at the Vegetable Garden (map id 1482), which is also the current room. Most of the picture is not the 3D scene but the Equipment & inventory window over it.

**What is drawn:**
- **Behind the window:** a dim 3D scene with dark ground, a wall with lit windows at upper left, and a few rocks at the top.
- **Equipment & inventory window (centre):** a paper-doll figure with slots. Armour pieces are shown, including a helm at top, a cuirass in the middle, and boots at the bottom. A red gem, a ring, and a golden item sit beside the figure. Two hand panels are labelled R and L, with a pickaxe and a sword-like item. A row of five small icons sits along the bottom.
- **Ground tab (right):** a list of 7 rows and 10 items: woody evergreen plant, many-branched shrub, bulb of garlic ×2, carrot ×2 (highlighted with a yellow border), potato ×2, onion, turnip. This matches the room's description text at upper left.
- **Buttons:** Pick up, Consider, More, and a Custom cmd field with Run. No Loot button is visible.
- **Bug report box:** "clickin here should try to LOOT", with a reply "You can't wear that on your body" and "You get a Grey Havens map" in the item replies area.

**What looks wrong against the request:**
- The request says a click here should try to LOOT. The only ground action shown is "Pick up". The ground list has no loot entry, and the "More" menu is closed, so the loot action may be hidden there (guess).
- The carrot row is highlighted, which may be the item the player clicked (guess).

**Also seen:** the paper-doll slots and the ground list overlap in the layout, and the chat log has mapedit ticket messages unrelated to the loot click.

**Likely target:** the Ground tab / Ground list in the Equipment & inventory window, in room 1482 (Vegetable Garden). Confidence is moderate for the window and ground list; low for which exact item or button was clicked.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Click a thing on the Ground tab: it is picked up, as by a click in the world.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1784.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 87eac4041ff0 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 87eac4041ff0
- verdict: land
- check: loot_dialog_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-a.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: hold
- check: loot_dialog_smoke
- remaining: A single click on a thing on the Ground tab only opens the "On the ground" list and picks up nothing.
- source: storage/topics/hardening-1230/verify/review-landed.md
- holders: indemma-reviewer (fresh, landed state)
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · 51e29bbe18b3 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 51e29bbe18b3
- verdict: land
- check: inventory_actions_smoke, loot_dialog_smoke
- source: storage/topics/hardening-1230/review-1784.md
- held_by: indemma-reviewer (fresh, landed state)
- answers: ground_press deleted, clicks wired to thing_press; ground stacks queued during a read; same reviewer read 51e29bbe18 and says land
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-31 · 51e29bbe18b3 · indemma-reviewer (fresh, ab6bdc2a)

- reviewer: indemma-reviewer (fresh, ab6bdc2a)
- day: 2026-12-31
- sha: 51e29bbe18b3
- verdict: land
- check: inventory_actions_smoke, loot_dialog_smoke
- source: storage/topics/hardening-1230/review-1784.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

---
id: "MAPEDIT.1763"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bad04f0a7aa7eef5a220a647ee4563d9"
requested_at: "2026-12-29T16:14:37Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "Food you eat now disappears from your inventory at once"}
topic_plan: "self"
fast_check: "char_items_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "d8770f79b743 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["char_items_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "d8770f79b743 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1763 — i already ate onion, but it is still showing in inventory like 30 seconds later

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
  "created_at": "2026-12-29T16:14:37Z",
  "description": "i already ate onion, but it is still showing in inventory like 30 seconds later",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 149766,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        1040,
        18.82,
        807.63
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "bad04f0a7aa7eef5a220a647ee4563d9",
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
    "received_at": "2026-12-29T16:14:43.297Z"
  }
}
```

## What the picture shows

**1. View:** This is not a 3D map view. It is a 2D client screenshot: the "Equipment & inventory" window floats over the game, with the minimap at top right. The camera data in the context (heading 0, pitch 45.8, position 1040, 18.8, 807.6) does not match anything visible. The player stands in Vegetable Garden (map id 1482), which the header shows.

**2. What is drawn:**
- **Left:** a paper-doll of worn gear: helmet top centre, cuirass, gauntlets, greaves and boots below, a pickaxe-like weapon in an "R" slot and a shield in an "L" slot.
- **Right, top:** an inventory list headed "Inventory (4)" with four rows: "an onion" (highlighted yellow, first row, no "flawless" tag), "a Dúnadan blade", "a steel claymore", "an imposing, golden mantle".
- **Right, middle:** a "Ground (3)" list with "bulb of garlic ×2" and "turnip".
- **Bottom:** action buttons (Eat, Taste, Wear, Hold, Drop, More), a custom-command bar, and an "Item replies" log reading "You get an onion." and "Wait for the current command; item actions require the updated MMapper bridge."
- **Floating box:** a "bug report:" text field containing "t is still showing in inventory like 30 seconds later".
- **Behind the window:** the transcript shows the room exits as -north-, [east], [south], with doors marked E and S.

**3. What looks wrong against the request:** The onion row is still listed in Inventory (4) after the player says they ate it. The row count and the "an onion" entry should drop once the onion is consumed. The reply log also says item actions are blocked until the MMapper bridge is updated, which fits the stale list. Nothing in the picture shows a map defect. No walls, rooms or exits are drawn incorrectly in the visible area.

**Also seen:** The game HUD shows the transcript and command bar with no obvious breakage.

**4. Likely target:** The request is about the inventory panel, not the map. It does not point at any captured room. The only captured room is Vegetable Garden (1482), and only as the player's location. Confidence that no map change is needed: high. Confidence that the issue is the inventory refresh in the client: moderate.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Food you eat now disappears from your inventory at once.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1763.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`char_items_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: char_items_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: char_items_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

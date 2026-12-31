---
id: "MAPEDIT.1777"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"
request_id: "681df299b764915b49a358f79b441820"
requested_at: "2026-12-29T23:49:17Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Open a container tab not yet looked into: it says what it is doing (looking, waiting, empty, closed) and fills", "visual": "Seen in the game: it says what it is doing (looking, waiting, empty, closed) and fills"}
topic_plan: "self"
fast_check: "inventory_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "26101ab7d3fe 2026-12-30"
review: {"reviewer": "indemma-reviewer (fresh, ab6bdc2a)", "day": "2026-12-31", "sha": "0beb86e13670", "verdict": "land", "check": ["inventory_actions_smoke", "equipment_doll_smoke", "shop_window_smoke"], "source": "storage/topics/hardening-1230/review-1777.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
stage: "handed-over"
branch: "fix/pouch-note-1231@0beb86e13670ea50c8faabe0c3cf8383cb7a962f"
worktree: "mume3d-hs-models"
stage_note: "reviewed LAND; gate PASSED; 10 of 11 smokes, the eleventh (startup_in_game) is red on main too"
assignment: {"session": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "name": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "machine": "archalpha", "worktree": "mume3d-hs-models", "branch": "fix/pouch-note-1231@0beb86e13670ea50c8faabe0c3cf8383cb7a962f", "started": "2026-12-31T02:15:11Z"}
---

# MAPEDIT.1777 — why doesnt content load for the sable pouch?

## Request and captured context

```json
{
  "context": {
    "current_room": "1672",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1672"
  },
  "created_at": "2026-12-29T23:49:17Z",
  "description": "why doesnt content load for the sable pouch?",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 123530,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        208.21,
        15.79,
        844.97
      ]
    },
    "format": "webp",
    "height": 1163,
    "width": 1920
  },
  "request_id": "681df299b764915b49a358f79b441820",
  "rooms": [
    {
      "authored": {
        "centre": [
          39,
          -87
        ],
        "frame": "space:seagull-inn-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          39,
          -87,
          0
        ]
      },
      "key": "mume:5422399",
      "map_id": "1672",
      "mmapper_cell": [
        39,
        -87,
        0
      ],
      "name": "Seagull Inn"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "86c4c606",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-29T23:49:24.505Z"
  }
}
```

## What the picture shows

**1. View:** The screenshot is a 2D client window over the 3D scene, not a map view. The camera context puts the viewpoint at heading 0 (north up), looking down 45.8° from height 15.8, with a 40° field of view. The viewed and current room is Seagull Inn (map id 1672).

**2. What is drawn:**
- **Background 3D scene:** a grey flagstone floor and a pale wall edge at the top. A round brown object sits lower left. Details are hard to make out behind the panel.
- **Equipment & inventory window:** a dark translucent panel covering the centre and right.
  - Left: a paper-doll silhouette with slots for helmet, cloak, cuirass, gauntlets, greaves and boots. A pickaxe-like weapon is in the right hand and a shield in the left.
  - Right: tabs Inventory (4), Keyring, Backpack, **Sable pouch** (selected), Ground. Below are a search field, "All types", "Server order", Grid/Stacked, and the text "Contents not loaded".
  - Buttons: Examine, Get..., Actions..., Sell (greyed).
  - Bottom: a "Ground (0)" dropdown, Maximize, and five item icons along the bottom edge, one outlined yellow (the pouch).
- **Bug report box:** "why doesnt content load for the sable pouch?", overlapping the Open/Close/Lock row.
- **Transcript (left):** shows a queued "#createticket: mapedit request" line.

**3. What looks wrong against the request:** The Sable pouch tab shows "Contents not loaded" instead of the pouch's items, which is the fault the request describes. Nothing in the picture shows a map or room-geometry problem.
- Also seen: the bug-report box covers part of the action-button row; the Sell button is greyed out.

**4. Captured rooms:** Seagull Inn, map id 1672 (key mume:5422399). I am fairly confident (about 80%) the request concerns the inventory panel rather than any room. I cannot tell from the picture which piece of the map, if any, it points at.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Open a container tab not yet looked into: it says what it is doing (looking, waiting, empty, closed) and fills.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1777.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Independent review 2026-12-30 · 87eac4041ff0 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-30
- sha: 87eac4041ff0
- verdict: land
- check: inventory_actions_smoke
- remaining: none
- source: storage/tmp/hardening/review-1230-a.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: inventory_actions_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Verification 2026-12-31: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the tab fills (content.png lists three things, empty.png says Empty), but while it waits it does not say what it is doing. In waiting.png the note is cut to 'Contents not', the start of the same words the player complained about; the part 'waiting to look inside' is not visible. Only the 'Stop waiting' button hints at it.

Look at: waiting.png, the note left of Examine at this window width: the state (waiting, looking, closed) must be readable, e.g. put first or on its own line; then picture waiting, looking and closed too

Pictures:
- <storage>/topics/hardening-1230/verify/batch2/MAPEDIT.1777/1672-player.png
- <storage>/topics/hardening-1230/verify/batch2/MAPEDIT.1777/1672-overview.png
- <storage>/topics/hardening-1230/verify/batch2/MAPEDIT.1777/content.png
- <storage>/topics/hardening-1230/verify/batch2/MAPEDIT.1777/empty.png
- <storage>/topics/hardening-1230/verify/batch2/MAPEDIT.1777/waiting.png

## Independent review 2026-12-31 · d9cde331561e · indemma-reviewer (fresh, ab6bdc2a)

- reviewer: indemma-reviewer (fresh, ab6bdc2a)
- day: 2026-12-31
- sha: d9cde331561e
- verdict: land
- check: inventory_actions_smoke, equipment_doll_smoke, shop_window_smoke
- source: storage/topics/hardening-1230/review-1777.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-31 · 0beb86e13670 · indemma-reviewer (fresh, ab6bdc2a)

- reviewer: indemma-reviewer (fresh, ab6bdc2a)
- day: 2026-12-31
- sha: 0beb86e13670
- verdict: land
- check: inventory_actions_smoke, equipment_doll_smoke, shop_window_smoke
- source: storage/topics/hardening-1230/review-1777.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

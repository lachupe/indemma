---
id: "MAPEDIT.1776"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d7a043acc01bc6f8802a17fe47992ed5"
requested_at: "2026-12-29T23:48:29Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Press I right after a command, in a fight, and first after login: equipment is asked in the frame of the press, inventory and ground on each reply; known contents stay shown", "visual": "Seen in the game: equipment is asked in the frame of the press, inventory and ground on each reply; known contents stay shown"}
topic_plan: "self"
fast_check: "inventory_smoke quiet_read_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "43af39e8c709 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["inventory_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "43af39e8c709 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
stage: "shots"
stage_note: "Missing to close: the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 Press I right after a command, in a fight, and first after login: equipment is asked in the frame of the press, inventory and ground on each reply; known contents stay shown"
---

# MAPEDIT.1776 — very long pause for the first time you open inventory. like 5 seconds at least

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
  "created_at": "2026-12-29T23:48:29Z",
  "description": "very long pause for the first time you open inventory. like 5 seconds at least",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 135806,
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
  "request_id": "d7a043acc01bc6f8802a17fe47992ed5",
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
    "received_at": "2026-12-29T23:48:36.272Z"
  }
}
```

## What the picture shows

**View**

The camera sits at (208.2, 15.8, 845.0), 15.8 units up, heading 0 (north), with a 40° field of view and a 45.8° downward tilt. The viewed and current room is Seagull Inn (map id 1672). The screenshot is mostly the Equipment & inventory window, so the 3D room is visible only at the edges.

**What is drawn**

- **Left of view, near:** a pale stone floor, a tall arched window with grey panes on a light wall, and a dark round object (barrel or stone) on the floor.
- **Centre-left, lower:** a long dark wooden bench or table.
- **Centre, floor:** an orange curved arc on the ground, possibly an exit or path marker (guess).
- **Top right:** beige wall and floor edge.
- **Lower right:** dark floor tiles.
- **Overlay:** the inventory window covers the centre and right. The chat log shows "Eldinor the owner and bartender of the Seagull Inn", and a bug-report box contains the request text.

**What looks wrong against the request**

The request describes a delay, not a geometry fault. The screenshot shows a status line "State refreshed. Inventory opened." and the request text "very long pause... like 5 seconds at least" on first opening the inventory. Nothing in the visible room geometry matches a map error. The visible room itself shows no obvious wrong geometry, though most of it is hidden by the window.

Also seen: the orange arc on the floor could be a stray marker or exit arrow (not confirmed). The minimap at top right has labels ("Ferry", a second label near "Seagull" area) that are too small to read reliably.

**Likely subject**

- **Seagull Inn, map id 1672** (key mume:5422399): high confidence this is the room the player was in and the subject of the report.
- The problem is most likely a client stall when the inventory first opens, not a map piece. The map should not need editing for this report.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Press I right after a command, in a fight, and first after login: equipment is asked in the frame of the press, inventory and ground on each reply; known contents stay shown.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1776.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Note 2026-12-30

Decision recorded in ADR 0606: opening the inventory is the player's own command and both lists are read once after login. Code on branch fix/reports-red-1230, not yet run in Godot.

## Independent review 2026-12-30 · 1eb4c18dc8a6 · fable

- reviewer: fable
- day: 2026-12-30
- sha: 1eb4c18dc8a6
- verdict: land
- check: inventory_smoke, quiet_read_smoke
- remaining: none
- source: storage/tmp/hardening/review-inventory3-fable.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-30 · dd87acf460a3 · indemma-reviewer (fresh, landed state)

- reviewer: indemma-reviewer (fresh, landed state)
- day: 2026-12-30
- sha: dd87acf460a3
- verdict: land
- check: inventory_smoke
- source: storage/topics/hardening-1230/verify/review-landed.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

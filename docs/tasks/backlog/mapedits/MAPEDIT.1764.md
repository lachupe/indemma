---
id: "MAPEDIT.1764"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "65369a1e660bf81aa3cc1f4528ccbfb9"
requested_at: "2026-12-29T16:15:06Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"visual": "An open inventory window no longer fills the transcript with repeated room descriptions"}
topic_plan: "self"
fast_check: "inventory_smoke"
deep_check: "none"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "hardening-swarm"]
landed: "f52d3427edb8 2026-12-30"
landed_work: "130edb333136"
review: {"reviewer": "indemma-reviewer", "day": "2026-12-29", "sha": "130edb333136", "verdict": "land", "check": ["inventory_smoke"], "remaining": "none", "source": "storage/tmp/hardening/review-all.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "f52d3427edb8 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1764 — i also do see all the look spam by inventory in the transcript. Should be hidden per my settings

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
  "created_at": "2026-12-29T16:15:06Z",
  "description": "i also do see all the look spam by inventory in the transcript. Should be hidden per my settings",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 146752,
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
  "request_id": "65369a1e660bf81aa3cc1f4528ccbfb9",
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
    "received_at": "2026-12-29T16:15:13.465Z"
  }
}
```

## What the picture shows

**View:** This is not a 3D map view. It is a client UI screenshot (1920×1163) showing the "Equipment & inventory" window over the game. The captured camera (heading 0, north up, pitched 45.8° down, field of view 40°) is not visible as a map. The only map-like element is a small minimap in the top right. The player's current and viewed room is Vegetable Garden (1482), shown top left with exits N, E (door), S (door).

**What is drawn:**
- **Background:** blurred green-brown outdoor ground, which is the game scene behind the window. No walls, doors, stairs, water, cliffs or buildings are readable.
- **Top left panel:** character portrait, HP 363/394, room title "Vegetable Garden #1482", and the exit labels.
- **Equipment window:** a paper-doll figure with armour slots, weapons (Dúnadan blade, steel claymore), and a Ground tab listing bulb of garlic ×2 and turnip.
- **Inventory list:** an onion, a Dúnadan blade, a steel claymore, and an imposing golden mantle.
- **Transcript panel (left, lower):** repeated lines of "A large potato is growing here", "A carrot is growing here", etc., each followed by "Exits: -north-, [east], [south]". These are room-description spam lines.
- **Bug report box:** the text "…the transcript. Should be hidden per my settings" is typed into a field.
- **Item replies:** "You get a piece of cheese from the throne of Mandos", "You get an onion", and the warning "Wait for the current command; item actions require the updated MMapper bridge."

**What looks wrong against the request:** The request says the inventory look output should be hidden in the transcript. The transcript shows room-description spam (the Vegetable Garden ground-item lines), not inventory listings. No inventory text is visibly repeated there. The spam is the room description repeating after each look, not the inventory itself.

**Also seen:** The item-action warning says the updated MMapper bridge is required. The transcript's "Exits" line matches the room's exit labels, so no obvious mismatch.

**Likely target:** Vegetable Garden, map id 1482 (current and viewed room). Confidence is high that the room is the one the request concerns. Confidence is low that the picture shows the look-spam filter itself, since the transcript repetition is room descriptions and the request is about inventory output.

_Read at intake on 2026-12-29 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- An open inventory window no longer fills the transcript with repeated room descriptions.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1764.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

## Validation

`inventory_smoke` holds the new check; the joined client branch fix/reports-all-1229 carries the change.

## Independent review 2026-12-29 · 03246b54fe92 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 03246b54fe92
- verdict: land
- check: inventory_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Independent review 2026-12-29 · 130edb333136 · indemma-reviewer

- reviewer: indemma-reviewer
- day: 2026-12-29
- sha: 130edb333136
- verdict: land
- check: inventory_smoke
- remaining: none
- source: storage/tmp/hardening/review-all.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.

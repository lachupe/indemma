---
id: "MAPEDIT.1785"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2724d9c998fdd3742c8d4e2edc33ea30"
requested_at: "2026-12-30T00:08:53Z"
reporter: "86c4c606"
track: "Hardening"
verification: {"scenario": "Pick a growing plant: no timeout message once it is carried", "visual": "Seen in the game: no timeout message once it is carried"}
topic_plan: "self"
fast_check: "inventory_actions_smoke"
deep_check: "tools/quick_gate.sh --landing"
landed: "ef58116b7d90 2026-12-30"
landed_work: "9438b8589138"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening", "hardening-swarm"]
review: {"reviewer": "indemma-reviewer (fresh, landed state)", "day": "2026-12-30", "sha": "dd87acf460a3", "verdict": "land", "check": ["inventory_actions_smoke"], "source": "storage/topics/hardening-1230/verify/review-landed.md", "landed": "ef58116b7d90 2026-12-30", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40"}
visual_proof: {"landed": "ef58116b7d90 2026-12-30", "scope": "e93248a8e525f4b64ceb68b06fb8bad903ba6540863d0e2f2c6c9a897b9be675", "cameras": ["1482|1040:8.73:797:200.7:21.1"], "pictures": ["<keep>/finds/after-pictures/MAPEDIT.1785/3774464375d928724a66a30b12d2a9685da98fb5505865bcf782ad26e39e0fe9-2026-12-31-1482-player.png", "<keep>/finds/after-pictures/MAPEDIT.1785/7d201e1d755d103fcd3bddcaed5f197f605637c87e50f70daf8de219a1d2ae39-2026-12-31-1482-overview.png", "<keep>/finds/after-pictures/MAPEDIT.1785/0ab9872953920bac5e28f78f44247de31f8bca7f7a0787bfe605eac7864ee37c-2026-12-31-helmet-came.png", "<keep>/finds/after-pictures/MAPEDIT.1785/1e7fe94a19ecb444b4caa16cfd4827cd34e545fc41bafe3ae7e971cff0582931-2026-12-31-nothing-came.png"], "condition": "Seen in the game: no timeout message once it is carried", "head": "dd87acf460a33d452029f491ba238659a1cd2c9b", "reason": "both asks, shown with a helmet given in words the client does not know, in place of a plant"}
closed: "2026-12-31"
---

# MAPEDIT.1785 — command observation timed out because we do not have a match for "you picked a X". We also do not co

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
  "created_at": "2026-12-30T00:08:53Z",
  "description": "command observation timed out because we do not have a match for \"you picked a X\". We also do not compare the inventory from before and after commnd, it seems",
  "kind": "change",
  "map": {
    "name": "map",
    "sha256": "290b69765db228609d7b9d25fe11acc812444f9432c3da9f01872812e522d6b2",
    "source": "map"
  },
  "picture": {
    "bytes": 129136,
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
  "request_id": "2724d9c998fdd3742c8d4e2edc33ea30",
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
    "received_at": "2026-12-30T00:08:59.447Z"
  }
}
```

## What the picture shows

**1. View:** The camera heading is 200.7°, so it looks roughly south-southwest, with the view tilted about 21° down from a height of about 8.7. The viewed and current room is Vegetable Garden (map id 1482). The capture is mostly a 2D overlay on top of the 3D scene, not a map view.

**2. What is drawn:**
- **Overlay panel (centre):** an "Equipment & inventory" window on the Ground tab, listing 6 rows and 9 items: many-branched shrub, bulb of garlic ×2, carrot ×2, potato ×2, onion, turnip.
- **Equipment doll (centre-left):** a figure with armour pieces, a red gem, a gold ring and a pickaxe-like tool in slot R, all drawn over a dark silhouette.
- **Item replies box (bottom):** "You can't wear that on your body", "You get a Grey Havens map", and "State refreshed. MMapper: command observation timed out; refresh before retrying."
- **Bug-report field:** a yellow-outlined text box reading "...nventory from before and after commnd, it seems", cut off at the end.
- **Chat log (left):** lines including "You pick a woody, many-stemmed plant.", "→ Rosemary" and several "→ Thyme" lines, plus the room header Vegetable Garden #1482 with exits N, E [door], S [door].
- **Background 3D scene:** brown dirt ground, a dark wall or post at the left edge, and a minimap at top right.

**3. What looks wrong against the request:**
- The line "You pick a woody, many-stemmed plant." is in the log with no matching pattern (the request's "you picked a X" case). The chat shows "You picked" is absent; the text is "You pick", so this is the likely unmatched line.
- The report text box shows "commnd", a typo in the user's note, not a map fault.
- Also seen: the item list is grouped with counts (×2), which is UI state, not map content.

**4. Likely target:** The request concerns the command-observation parser and the inventory before/after comparison, not a map piece. The room it relates to is Vegetable Garden (1482). Confidence that the picture is about the chat-parsing and inventory-diff logic is high; confidence about the exact unmatched string is moderate, since the log line is the only visible candidate.

_Read at intake on 2026-12-30 from the player's picture of the view (claude-haiku-5-5); the picture is not kept with the ticket and nothing needs it._

## Acceptance

- Pick a growing plant: no timeout message once it is carried.

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Request picture

<keep>/finds/request-pictures/MAPEDIT.1785.webp (the player's view when asking; kept for the verifier and the user, FIX.791)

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

## Verification 2026-12-31: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/MAPEDIT.1785/3774464375d928724a66a30b12d2a9685da98fb5505865bcf782ad26e39e0fe9-2026-12-31-1482-player.png
- <keep>/finds/after-pictures/MAPEDIT.1785/7d201e1d755d103fcd3bddcaed5f197f605637c87e50f70daf8de219a1d2ae39-2026-12-31-1482-overview.png
- <keep>/finds/after-pictures/MAPEDIT.1785/0ab9872953920bac5e28f78f44247de31f8bca7f7a0787bfe605eac7864ee37c-2026-12-31-helmet-came.png
- <keep>/finds/after-pictures/MAPEDIT.1785/1e7fe94a19ecb444b4caa16cfd4827cd34e545fc41bafe3ae7e971cff0582931-2026-12-31-nothing-came.png

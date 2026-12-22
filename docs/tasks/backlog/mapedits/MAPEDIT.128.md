---
id: "MAPEDIT.128"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.128"
owner: "unassigned"
request_id: "86a35346b1a3f1aef3d82d0f39e35225"
requested_at: "2026-10-26T15:28:59Z"
closed: "2026-11-02"
---

# MAPEDIT.128 — This room should be under the bridge, which is located like one east and above. The rom to the north

## Request and captured context

```json
{
  "context": {
    "current_room": "1384",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1384"
  },
  "created_at": "2026-10-26T15:28:59Z",
  "description": "This room should be under the bridge, which is located like one east and above. The rom to the north may be an instance. It is obviously and indoors with one way out to the see",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "86a35346b1a3f1aef3d82d0f39e35225",
  "rooms": [
    {
      "authored": {
        "centre": [
          62.0,
          -75.75
        ],
        "frame": "",
        "size": [
          1.0,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          62.0,
          -76.0,
          0.0
        ]
      },
      "key": "fp:eb2b75931fcb",
      "map_id": "1384",
      "mmapper_cell": [
        62,
        -76,
        -1
      ],
      "name": "Beneath a Large Bridge"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance (2026-10-26):
Batch: MAPEDIT.128-137 (the Grey Havens road batch), branch `claude/mapedit-128-136-havens-road`, one quick gate (see MAPEDIT.128). Captures off screen on arch: `~/mume/storage/mapedit128/` (before = main c515a7520; after*); review page: the batch's picture page.
- **Reading**: Beneath a Large Bridge 1384 ("The bridge above blocks out any view of the sky ... plummets towards the north into darkness") stood on Harlond East Gate's cell (62,-76; MMapper 62,-76,-1, the storey dropped); Within a Rocky Passage 100528 ("must have one time been completely filled with water ... Rushing water leads west towards what seems to be the outside ... a steep drop") on Amidst Rough Waters 104382's cell, a grey walled box on the gulf.
- **Edit** (spec `tools/place_by_hand/mapedit128_136.json`): 1384 `position` (63,-76) in Bridge before the Grey Havens 257's cell, `was` (62,-76,-1), under the deck as MAPEDIT.89; `space:within-a-rocky-passage` a hand instance (cave), front `1384 north`, its Portal `look: none` (the way in is 1384's own north side). Tried and dropped: the layout's rock mouth in the bridge's cell (it stood over the deck) and one in 256's cell (it sank the cell).
- **Result**: from above the bridge, bank and river read as on main, the box on the gulf gone; 1384 under the deck, 1375's way west one step. The passage is a small walled pool room with its one-way climb west. 1384's eye view under the deck is dark (as at the Small Bridge's underpass, 17694). place_by_hand check: only the instance's ways "do not meet" (as for every instance).
- **Undo**: drop the 1384 line and `space:within-a-rocky-passage` (tagged mapedit128-136).
- **Visual**: not accepted yet (the user's look).
- **Batch gate** (arch, 9046d7087, `tools/quick_gate.sh --base=origin/main` with hand_edits_hold, space_model, space_portals, local_spaces_synthetic, layout_order, clashes, found_stale, found_fresh, lost_places, overlay_provenance, overlay_keys, doors, growth_doors, outdoor_doors, presentation, discovery, town_sides smokes): 31 of 33, python 90 passed. Fails: `found_fresh_smoke` (found.json made before the batch) and `hand_edits_hold_smoke` on 1384 alone (found.json still holds it at 62,-75.75; `found_refresh.sh --dry-run` puts it at 63,-76 under the bridge by rule L-2b). Both clear with the found refresh by its writer.
- **Release bake**: needed for MAPEDIT.129/130 (side_kinds.json face kinds) and 137 (land under the forest).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.

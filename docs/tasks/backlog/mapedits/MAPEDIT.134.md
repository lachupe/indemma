---
id: "MAPEDIT.134"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.134"
owner: "unassigned"
request_id: "089e63993d0ec595f1307f457d873074"
requested_at: "2026-10-26T15:35:37Z"
closed: "2026-11-02"
---

# MAPEDIT.134 — I think this exact room may actually be place "in the world"

## Request and captured context

```json
{
  "context": {
    "current_room": "108301",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108301"
  },
  "created_at": "2026-10-26T15:35:37Z",
  "description": "I think this exact room may actually be place \"in the world\"",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "089e63993d0ec595f1307f457d873074",
  "rooms": [
    {
      "authored": {
        "centre": [
          56.0,
          -76.0
        ],
        "frame": "space:entranceway-inside-a-farmhouse",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:entranceway-inside-a-farmhouse",
        "position": [
          56.0,
          -76.0,
          0.0
        ]
      },
      "key": "mume:6785199",
      "map_id": "108301",
      "mmapper_cell": [
        63,
        -80,
        0
      ],
      "name": "A Garden of Herbs and Flowers"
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
- **Reading**: A Garden of Herbs and Flowers 108301 ("To the south, the garden ends at a houses's wall"), put in the farmhouse instance by MAPEDIT.39; the user now: in the world.
- **Edit** (layer by hand; `mapedit39_farmhouse.json` rewritten in schema 4 to match, it no longer applied): the farmhouse's `add` and the garden's `local` line dropped; its Portal one cell (63,-81, was 63,-80.5 size 1x2). The garden stands in its MMapper cell (63,-80), its west door into the kitchen a way into the instance.
- **Result**: the garden in the world, the farmhouse south of it.
- **Undo**: put back MAPEDIT.39's portal (at 63,-80.5, size 1x2), `add` [mume:6785199] and the garden's local line (the commit before).
- **Found**: the farmhouse's footprint changed: found refresh by its writer.
- **Visual**: not accepted yet.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.

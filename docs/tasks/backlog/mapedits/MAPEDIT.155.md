---
id: "MAPEDIT.155"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.155"
owner: "unassigned"
request_id: "16d52d34be0028030163bd7ce5ce60e3"
requested_at: "2026-10-26T19:29:07Z"
closed: "2026-11-02"
---

# MAPEDIT.155 — there is no exit west

## Request and captured context

```json
{
  "context": {
    "current_room": "15646",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15646"
  },
  "created_at": "2026-10-26T19:29:07Z",
  "description": "there is no exit west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "16d52d34be0028030163bd7ce5ce60e3",
  "rooms": [
    {
      "authored": {
        "centre": [
          382.0,
          -88.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          382.0,
          -88.0,
          2.2291100025177
        ]
      },
      "key": "mume:2415140",
      "map_id": "15646",
      "mmapper_cell": [
        382,
        -88,
        0
      ],
      "name": "A Hilly Plain"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-10-26): readings.json hand entries: 15646 west and 15722 east thorns, height high, boundaries hedge. Cause: the land steps ~3.4 there and the face dressing (low tufts) took over the thorns, so the side read open. Undo: drop the two entries (and readings_sides.json rebuilds).

Batch: MAPEDIT.150-158 + FIX.302, branch claude/mapedit-150-158-bruinen (bde18f40d), spec tools/place_by_hand/mapedit150_158.json; arrows 291 -> 287 (gone: 6981<->6762, 7045<->7505; none new); gate: quick_gate on arch at 38729631b: 14/15 Godot + 31 python passed; red found_fresh_smoke only (the found refresh, the writer's); pictures: https://claude.ai/artifact/Vwm47vTwW14Atz3riGvoVw. Found refresh: needed (layout_hand rooms 13, spaces 2; the designated writer). 

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.

---
id: "MAPEDIT.1276"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5339a7184e4e0135262be7148047d35e"
requested_at: "2026-11-28T00:48:47Z"
closed: "2026-12-02"
---

# MAPEDIT.1276 — this room should be 1w, exactly above parent room

## Request and captured context

```json
{
  "context": {
    "current_room": "14631",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14631"
  },
  "created_at": "2026-11-28T00:48:47Z",
  "description": "this room should be 1w, exactly above parent room",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "5339a7184e4e0135262be7148047d35e",
  "rooms": [
    {
      "authored": {
        "centre": [
          348,
          -168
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
          348,
          -168,
          10.5638589859009
        ]
      },
      "key": "mume:3760966",
      "map_id": "14631",
      "mmapper_cell": [
        348,
        -168,
        0
      ],
      "name": "In the Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:48:53.837Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/misty-west-1129, spec tools/place_by_hand/hand_20261129_misty_west.json (applied; one spec for the batch). No bake: shows after the coordinator's landing bake. Done. In the Tree 14631 one cell west, (347,-168) storey 1, over A Mountain Ridge 14702 (its way up); south it sits over the ledge 14676. Undo: drop the 14631 line. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/misty-west-1129@219116b24, spec tools/place_by_hand/hand_20261129_misty_west.json (+ HS.781-783, sides line mapedit-1278-shadowy-lake-west); space_dump --against shows only the batch rooms and spaces; tests/test_specs_apply.py OK; waits for the coordinator's landing bake.

## Root cause (2026-12-02)

Covered by FIX.791 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

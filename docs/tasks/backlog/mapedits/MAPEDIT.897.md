---
id: "MAPEDIT.897"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ea0f5a7afe3b659a5001af84ff9b668d"
requested_at: "2026-11-16T21:26:39Z"
closed: "2026-11-18"
---

# MAPEDIT.897 — in this marches as well, suddenly they are fully covered with rocks

## Request and captured context

```json
{
  "context": {
    "current_room": "99471",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99471"
  },
  "created_at": "2026-11-16T21:26:39Z",
  "description": "in this marches as well, suddenly they are fully covered with rocks",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ea0f5a7afe3b659a5001af84ff9b668d",
  "rooms": [
    {
      "authored": {
        "centre": [
          229,
          -73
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
          229,
          -73,
          0.17386956512928
        ]
      },
      "key": "mume:6795025",
      "map_id": "99471",
      "mmapper_cell": [
        229,
        -73,
        0
      ],
      "name": "Sedges"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:26:44.698Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-16, branch fix/separators-marsh, with FIX.547): a code rule, no authored edit and so no undo. The white rock
lines were the `shore` enclosure (a row of stones, bake/side_pieces.py SPEC shore) the side pass laid on every opening between
SHALLOW rooms, so every marsh room stood in a ring of stones whatever its exits. A marsh's openings are now reeds (side_marsh.kind():
759 openings map-wide); its closed sides drop rock and stone walls unless its words say rock, its floor strews no rocks.
Room: 99471 Sedges (SHALLOW, marshiness 1.0); all its openings are reed_bed in the preview's sides.json. Pictures: arch storage/tmp/ribbons/b5 (release) vs a5 (branch).
Visual acceptance: pending (the whole room, after the package's bake).

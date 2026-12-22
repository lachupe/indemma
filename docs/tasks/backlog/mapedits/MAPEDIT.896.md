---
id: "MAPEDIT.896"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f7a40ff1c9791e2fbebd01088e5ccd77"
requested_at: "2026-11-16T21:26:06Z"
closed: "2026-11-18"
---

# MAPEDIT.896 — why are there white rocks everywhere in the marshes. Even if the exits are open, it is still almost 

## Request and captured context

```json
{
  "context": {
    "current_room": "11836",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11836"
  },
  "created_at": "2026-11-16T21:26:06Z",
  "description": "why are there white rocks everywhere in the marshes. Even if the exits are open, it is still almost covered with the rocks. This white rock lines. And i mean, it doesn't look bad. It only looks strange, because they are literally in every room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f7a40ff1c9791e2fbebd01088e5ccd77",
  "rooms": [
    {
      "authored": {
        "centre": [
          254,
          -175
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
          254,
          -175,
          -0.055195651948452
        ]
      },
      "key": "mume:6797282",
      "map_id": "11836",
      "mmapper_cell": [
        254,
        -175,
        0
      ],
      "name": "In the Swamps"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:26:11.624Z"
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
Room: 11836 In the Swamps (SHALLOW, marshiness 1.0); all its openings are reed_bed in the preview's sides.json. Pictures: arch storage/tmp/ribbons/b5 (release) vs a5 (branch).
Visual acceptance: pending (the whole room, after the package's bake).

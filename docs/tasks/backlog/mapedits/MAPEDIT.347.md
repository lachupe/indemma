---
id: "MAPEDIT.347"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6137f7348c7e2cd870533e55bd35a9ab"
requested_at: "2026-11-07T00:21:27Z"
closed: "2026-11-15"
---

# MAPEDIT.347 — yet again, there is exit north. It is an instance, but on the map I see a whole room space to the no

## Request and captured context

```json
{
  "context": {
    "current_room": "110373",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110373"
  },
  "created_at": "2026-11-07T00:21:27Z",
  "description": "yet again, there is exit north. It is an instance, but on the map I see a whole room space to the north and only then there is an entrance on the cliff side",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6137f7348c7e2cd870533e55bd35a9ab",
  "rooms": [
    {
      "authored": {
        "centre": [
          223,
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
          223,
          -85,
          2.3802649974823
        ]
      },
      "key": "mume:9798646",
      "map_id": "110373",
      "mmapper_cell": [
        223,
        -85,
        0
      ],
      "name": "Curving Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:21:32.846Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Sandy Cave drawn as an instance; its door stands in the cliff on Curving Valley's north side (portal 223,-84.75), no room block to the north. Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).

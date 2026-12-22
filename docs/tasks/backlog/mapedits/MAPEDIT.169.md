---
id: "MAPEDIT.169"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.169"
owner: "unassigned"
request_id: "0af1337bd92464bdf11d99ed2b8cc454"
requested_at: "2026-10-28T22:12:58Z"
closed: "2026-11-28"
---

# MAPEDIT.169 — are this and surrounding rooms actually not underground? I'd say they should be part of the same ins

## Request and captured context

```json
{
  "context": {
    "current_room": "118959",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118959"
  },
  "created_at": "2026-10-28T22:12:58Z",
  "description": "are this and surrounding rooms actually not underground? I'd say they should be part of the same instance as the rest of the rooms around",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0af1337bd92464bdf11d99ed2b8cc454",
  "rooms": [
    {
      "authored": {
        "centre": [
          378.0,
          -132.0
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
          378.0,
          -132.0,
          14.2663040161133
        ]
      },
      "key": "mume:8648222",
      "map_id": "118959",
      "mmapper_cell": [
        378,
        -132,
        0
      ],
      "name": "Dark Stream"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e4-redhorn, branch mapedit/1107-e4-redhorn): Dark Stream 118959 and its four neighbours (Subterranean River 119147, Freezing Torrent 118958, Swirling Pool 119150, Noisy Grotto 119151: all DARK, 'to an underground chamber') now belong to the Troll Caves instance with the rest of the cave (space:the-troll-caves, 5 rooms added); the trial shows them in that space at storeys -4/-3, the capture shows the stream and pool as a cave room group, the found refresh holds. Needs --force (the entry is restated; its 194-room list is kept). Undo: drop the entry space:the-troll-caves from spec hand-20261107-e4-redhorn (the 5 rooms go back to the world). Visual acceptance: pending.

Capture rooms: 118959

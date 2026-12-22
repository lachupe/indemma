---
id: "MAPEDIT.534"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "92b34bde4c7822d2ba645dcc6b4adb4e"
requested_at: "2026-11-09T22:43:29Z"
closed: "2026-11-14"
---

# MAPEDIT.534 — keep this are one instance. i mean this 3 rooms (E and E N) and the zone to the N

## Request and captured context

```json
{
  "context": {
    "current_room": "12813",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12813"
  },
  "created_at": "2026-11-09T22:43:29Z",
  "description": "keep this are one instance. i mean this 3 rooms (E and E N) and the zone to the N",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "92b34bde4c7822d2ba645dcc6b4adb4e",
  "rooms": [
    {
      "authored": {
        "centre": [
          300.0,
          -184.0
        ],
        "frame": "space:secluded-village",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:secluded-village",
        "position": [
          300.0,
          -184.0,
          0.0
        ]
      },
      "key": "mume:536599",
      "map_id": "12813",
      "mmapper_cell": [
        300,
        -184,
        0
      ],
      "name": "Village Training Ground"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch B1 2026-11-10, spec `tools/place_by_hand/hand_20261110_eregion_village.json`, branch mapedit/eregion-village-b1): the Secluded Village stays the one hand instance `space:secluded-village` (14 rooms: the Village Training Ground 12813, the village 12812 east, the Wooden Temple 12811 east-north, and the zone north: the Wooden Hut 12814, Underground Cavern 12815, Secret Room 12816, Underground Stream 116452 and the rest). The rules had also made the 11 rooms north of the training ground a cave of their own (`space:bend-in-the-underground-stream`, entered north from 12813); it is turned down, so nothing splits the village.
Undo: drop the space:bend-in-the-underground-stream entry from the spec and apply again (or from data/overlays/layout_hand.json).
Visual acceptance: pending (the user's look after the landing).

## Update 2026-11-13 (ThinkPad worker, tickets from the user walk)

2026-11-13: 12815 Underground Cavern and the room south draw no floor, only walls (user screenshot). Class ticket: FIX.480.

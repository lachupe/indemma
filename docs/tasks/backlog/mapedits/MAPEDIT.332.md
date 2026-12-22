---
id: "MAPEDIT.332"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7998a72557aa18a103386900c97a5c3a"
requested_at: "2026-11-06T23:56:30Z"
closed: "2026-11-15"
---

# MAPEDIT.332 — the tower to the east sits like two east. It needs to be replaced with proper, lower, thicker tower,

## Request and captured context

```json
{
  "context": {
    "current_room": "87",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "87"
  },
  "created_at": "2026-11-06T23:56:30Z",
  "description": "the tower to the east sits like two east. It needs to be replaced with proper, lower, thicker tower, which presetns obvious visible entrance to the west (my east)",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7998a72557aa18a103386900c97a5c3a",
  "rooms": [
    {
      "authored": {
        "centre": [
          33,
          -45.25
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          33,
          -45,
          11.0631790161133
        ]
      },
      "key": "mume:5213486",
      "map_id": "87",
      "mmapper_cell": [
        33,
        -45,
        0
      ],
      "name": "End of the Worn Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-06T23:56:36.172Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): spec lhun_tower.json: the tower's footprint starts at the trail's east edge (34.15,-45, 1.3 wide), 9 high instead of 12; the lower thicker model is FEAT.96. Not yet seen (trial 09:58 pictured it: tower beside the hut). Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

## Related

Sent through the share Worker (FEAT.125). The guard tower at End of the Worn Trail 87 is also FEAT.96 (Meshy buildings remodel: the kit round tower meanwhile) and FEAT.97 (archways).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

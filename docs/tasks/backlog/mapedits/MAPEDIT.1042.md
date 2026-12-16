---
id: "MAPEDIT.1042"
kind: "mapedit"
status: "parked"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b40ef2cad7ac9931967c7baf99253839"
requested_at: "2026-11-19T00:06:52Z"
---

# MAPEDIT.1042 — i think this is a legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "113527",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113527"
  },
  "created_at": "2026-11-19T00:06:52Z",
  "description": "i think this is a legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b40ef2cad7ac9931967c7baf99253839",
  "rooms": [
    {
      "authored": {
        "centre": [
          520,
          -67
        ],
        "frame": "space:faine-s-lair",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:faine-s-lair",
        "position": [
          520,
          -67,
          0
        ]
      },
      "key": "mume:2697699",
      "map_id": "113527",
      "mmapper_cell": [
        520,
        -67,
        0
      ],
      "name": "Faine's Lair"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:06:57.546Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Moved out of the pack: Faine's Lair is a player's legend home (a possessive name), which place work skips.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> not a legendhome yet

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: mark Faine's Lair 113527 a legend home (a player's home, a possessive name): place work skips it. This overrides 'not a legendhome yet' of 2026-11-20. Parked: no drawing work; the mark is the decision, to be read by the place/legend-home list when that exists.

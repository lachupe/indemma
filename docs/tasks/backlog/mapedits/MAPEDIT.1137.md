---
id: "MAPEDIT.1137"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "50f6505a0f7844142f9dfce51521b97a"
requested_at: "2026-11-20T01:13:04Z"
stage: "shots"
branch: "mapedit/land-rest-1201"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1137 — east should be closed a bit better

## Request and captured context

```json
{
  "context": {
    "current_room": "112027",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112027"
  },
  "created_at": "2026-11-20T01:13:04Z",
  "description": "east should be closed a bit better",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "50f6505a0f7844142f9dfce51521b97a",
  "rooms": [
    {
      "authored": {
        "centre": [
          600.25,
          -75
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          600,
          -75,
          1.95397412776947
        ]
      },
      "key": "fp:bfe3ed480e57",
      "map_id": "112027",
      "mmapper_cell": [
        600,
        -75,
        0
      ],
      "name": "Bottom of a Chasm"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:13:09.346Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker 2026-12-01 (branch mapedit/land-rest-1201): changed: hand side line `mapedit1137-1138-chasm-walls` (data/overlays/sides_hand.json): Bottom of a Chasm 112027's east side and 112026's west side drawn as cliffs, the chasm's walls (were a mountain slope east, rock west). Undo: drop the line. Shows after the next bake.

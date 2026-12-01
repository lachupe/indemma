---
id: "MAPEDIT.1011"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "acb546b10ecdc930701a785f6b994eb7"
requested_at: "2026-11-18T23:27:17Z"
stage: "shots"
branch: "mapedit/land-rest-1201"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1011 — the exit west here is completelly broken. it takes a full everest climb to get westr

## Request and captured context

```json
{
  "context": {
    "current_room": "8442",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8442"
  },
  "created_at": "2026-11-18T23:27:17Z",
  "description": "the exit west here is completelly broken. it takes a full everest climb to get westr",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "acb546b10ecdc930701a785f6b994eb7",
  "rooms": [
    {
      "authored": {
        "centre": [
          460,
          -50.75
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
          460,
          -51,
          7.53057050704956
        ]
      },
      "key": "mume:6678254",
      "map_id": "8442",
      "mmapper_cell": [
        460,
        -51,
        0
      ],
      "name": "Broken Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:27:22.833Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker 2026-12-01 (branch mapedit/land-rest-1201): changed: land walk LW.3 (data/overlays/land_hand.json `walks`): the road west from Broken Trail 8442 (floor 34.7) to Broken Trail 8443 (39.2) walked at most 0.3 steep (a modest trail slope, the grade of LW.2; the words give no number). Undo: drop LW.3. Shows after the next bake.

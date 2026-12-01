---
id: "MAPEDIT.1166"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d2e58030217425f4fbe694a1bcffda68"
requested_at: "2026-11-24T00:33:20Z"
stage: "shots"
branch: "mapedit/simple-1127@a2a945f06"
stage_note: "landed 2026-11-27; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1166 — why is this trail elven surface?

## Request and captured context

```json
{
  "context": {
    "current_room": "172",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "172"
  },
  "created_at": "2026-11-24T00:33:20Z",
  "description": "why is this trail elven surface?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d2e58030217425f4fbe694a1bcffda68",
  "rooms": [
    {
      "authored": {
        "centre": [
          48,
          -50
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
          48,
          -50,
          1.23174250125885
        ]
      },
      "key": "mume:15026239",
      "map_id": "172",
      "mmapper_cell": [
        48,
        -50,
        0
      ],
      "name": "Worn Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-24T00:33:26.471Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): Worn Trail 172 gets road_style dirt (simple_1127_edits.json). Bake-read: the live capture is unchanged (the trail still draws as a stone road), so check after the next bake; if still elven, the road surface comes from the elven region rule, not this line. Undo: drop the line. Visual acceptance: pending.

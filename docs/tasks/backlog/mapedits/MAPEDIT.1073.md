---
id: "MAPEDIT.1073"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "890c0c479a00e5dbb7130ca8f1936442"
requested_at: "2026-11-19T01:07:43Z"
stage: "shots"
branch: "mapedit/land-rest-1201"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1073 — the barricade should be placed atr the eastern corner

## Request and captured context

```json
{
  "context": {
    "current_room": "111298",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111298"
  },
  "created_at": "2026-11-19T01:07:43Z",
  "description": "the barricade should be placed atr the eastern corner",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "890c0c479a00e5dbb7130ca8f1936442",
  "rooms": [
    {
      "authored": {
        "centre": [
          585,
          -82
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
          585,
          -82,
          1.3158118724823
        ]
      },
      "key": "mume:6051562",
      "map_id": "111298",
      "mmapper_cell": [
        585,
        -82,
        0
      ],
      "name": "Obstruction in the Old Forest Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:07:49.087Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): needs the user: 111298's words put the obstruction of uprooted trees south across the road (the only exit is west); the request moves it to the eastern corner. Which way does the road run there?

Worker 2026-12-01 (branch mapedit/land-rest-1201): changed: hand side lines `mapedit1073-111298-obstruction-east` (east: rock, the obstruction heap the words' "massive obstruction of uprooted trees" drew south) and `mapedit1073-111298-forest-south` (south: growth, the plain forest edge) in data/overlays/sides_hand.json. Read: the barricade at the east end, where the road would go on toward the other Obstruction 111837 (its only way is west). Undo: drop both lines. Shows after the next bake.

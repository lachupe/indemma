---
id: "MAPEDIT.710"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "mapedit-710"
request_id: "0e683d913ad132e004b99b3532a98c53"
requested_at: "2026-11-13T22:03:49Z"
implementers: ["2e41063a-4e31-462d-821c-c668be47cf7c", "mapedit-710"]
stage: "in-progress"
branch: "claude/mapedit-710-585493"
worktree: "mapedit-710-585493"
assignment: {"session": "2e41063a-4e31-462d-821c-c668be47cf7c", "name": "mapedit-710", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mapedit-710-585493", "branch": "claude/mapedit-710-585493", "started": "2026-12-23T19:09:35Z"}
---

# MAPEDIT.710 — character sinks in the ground when coming from above

## Request and captured context

```json
{
  "context": {
    "current_room": "16350",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "16350"
  },
  "created_at": "2026-11-13T22:03:49Z",
  "description": "character sinks in the ground when coming from above",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0e683d913ad132e004b99b3532a98c53",
  "rooms": [
    {
      "authored": {
        "centre": [
          389.18798828125,
          -155.0
        ],
        "frame": "space:the-east-gate-of-moria",
        "size": [
          0.625,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          389.0,
          -155.0,
          13.3554782867432
        ]
      },
      "key": "mume:11552335",
      "map_id": "16350",
      "mmapper_cell": [
        389,
        -155,
        0
      ],
      "name": "Threshold of Moria"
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

Triage 2026-11-14 (arch): put back, game code: the body sinking into the ground on the Threshold of Moria 16350 when it comes down the marble stair from The Great Gates 17903 is the footing of the miniature's rooms against the land, FIX.366 (miniature rooms stand off the land; the east gate of Moria is one of its five spaces); no hand data sets where a body stands on arrival. Status open.

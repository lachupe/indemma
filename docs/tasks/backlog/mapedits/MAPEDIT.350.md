---
id: "MAPEDIT.350"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4dd33713a553ccec1493289eb0dcbe85"
requested_at: "2026-11-07T00:28:24Z"
landed: "369596246582 2026-12-21"
stage: "shots"
stage_note: "landed 2026-12-21: its rooms changed in the package of FIX.798 (tied feed); next: tools/verify_tickets.py capture --queue, a verifier's verdicts, apply"
---

# MAPEDIT.350 — room east is named in the hill, but there is no hill to the east somehow

## Request and captured context

```json
{
  "context": {
    "current_room": "120256",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120256"
  },
  "created_at": "2026-11-07T00:28:24Z",
  "description": "room east is named in the hill, but there is no hill to the east somehow",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4dd33713a553ccec1493289eb0dcbe85",
  "rooms": [
    {
      "authored": {
        "centre": [
          222,
          -100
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
          222,
          -100,
          3.85529899597168
        ]
      },
      "key": "mume:15265321",
      "map_id": "120256",
      "mmapper_cell": [
        222,
        -100,
        0
      ],
      "name": "Boulder-covered Hilltops"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:28:29.875Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.376.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.376 (open); stays open until that fix lands.

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Left open: block B7 (land heights, the planes solve) via FIX.376 (hill-named rooms on flat land), for the Caves session. Boulder-covered Hilltops 120256 has ways N, S, E, W; the hill east is the relief rule's.

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Audit 2026-12-20

Moved misfiled `owner: FIX.376` (status `superseded`) out of `owner` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

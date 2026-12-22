---
id: "MAPEDIT.969"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "574f37cfd831ed56623d6a12e982d511"
requested_at: "2026-11-17T22:15:48Z"
closed: "2026-12-12"
---

# MAPEDIT.969 — why is there fence east, on the mountain

## Request and captured context

```json
{
  "context": {
    "current_room": "13916",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13916"
  },
  "created_at": "2026-11-17T22:15:48Z",
  "description": "why is there fence east, on the mountain",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "574f37cfd831ed56623d6a12e982d511",
  "rooms": [
    {
      "authored": {
        "centre": [
          322,
          -212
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
          322,
          -212,
          6.1328125
        ]
      },
      "key": "mume:15369934",
      "map_id": "13916",
      "mmapper_cell": [
        322,
        -212,
        0
      ],
      "name": "Raised Plains"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T22:15:53.685Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): 13916's east side (a floor drop of 12.2 units, drawn as a fence 'wall' by the side table) gets a hand side kind cliff (side_kinds in simple_1127_edits.json). Bake-read: the live capture is unchanged, the cliff shows after the next bake. Undo: drop the line. Visual acceptance: pending.

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> fence pieces still visible on the mountain slope in low and side-east views

Look at: 13916 east side

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.969/13916-play-east.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.969/13916-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.969/13916-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/simple-1127 gone (2026-12-01); back to the open pool.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

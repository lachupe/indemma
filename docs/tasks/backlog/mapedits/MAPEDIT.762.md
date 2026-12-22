---
id: "MAPEDIT.762"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "806cb6957a532a5adf48c5b3348aabdd"
requested_at: "2026-11-14T18:28:24Z"
closed: "2026-12-12"
---

# MAPEDIT.762 — Floor is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "109573",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109573"
  },
  "created_at": "2026-11-14T18:28:24Z",
  "description": "Floor is missing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "806cb6957a532a5adf48c5b3348aabdd",
  "rooms": [
    {
      "authored": {
        "centre": [
          354,
          -163
        ],
        "frame": "space:concealed-fort-in-the-rock",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:concealed-fort-in-the-rock",
        "position": [
          354,
          -163,
          0
        ]
      },
      "key": "mume:12479244",
      "map_id": "109573",
      "mmapper_cell": [
        354,
        -163,
        0
      ],
      "name": "Deformed Tunnel Junction"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:28:29.601Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Re-check 2026-11-22 (fix/broken-ground worker, current main 52f6d13ec)

Off-screen picture (`storage/tmp/brokenground/a5/f109573.png`): the Deformed Tunnel Junction has its grey cave floor
(FIX.480). Looks fixed; waits for the user's look.

## Picture check 2026-12-11

Room 109573, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b4/MAPEDIT.762/109573-play-north.png (one orbit view, laptop).

Verdict: pass. Rock floor is present under the marker across the whole room; nothing missing.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: pass (Rock floor is present under the marker across the whole room; nothing missing.)

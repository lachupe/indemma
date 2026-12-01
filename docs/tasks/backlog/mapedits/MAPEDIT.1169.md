---
id: "MAPEDIT.1169"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6a1f45ba62219e8b7758e4d11aefe1c6"
requested_at: "2026-11-25T22:09:18Z"
stage: "shots"
branch: "mapedit/land-300-1201"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1169 — this is a waterfall, not a small one apparenlty. We somehow have no heights. Check the area and desc

## Request and captured context

```json
{
  "context": {
    "current_room": "22360",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "22360"
  },
  "created_at": "2026-11-25T22:09:18Z",
  "description": "this is a waterfall, not a small one apparenlty. We somehow have no heights. Check the area and descs",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "6a1f45ba62219e8b7758e4d11aefe1c6",
  "rooms": [
    {
      "authored": {
        "centre": [
          382,
          -197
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
          382,
          -197,
          3.52582597732544
        ]
      },
      "key": "mume:9037525",
      "map_id": "22360",
      "mmapper_cell": [
        382,
        -197,
        0
      ],
      "name": "The Falls of Mist"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:09:23.746Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): the fall stated: landmark LM.falls-of-mist (data/overlays/landmarks_hand.json) with a `fall` fact, top The Falls of Mist 22360, foot Within a Pool of Thunder 22339, drop 6 (no feet in the words; "down into a mist shrouded emptiness far below": about sixty feet at a tenth of the feet, between the Glanduin's 3 and the Bruinen's 8). The last bake had both at 16.2. The story stands the top over the foot and the water stage lets the water downstream down with it (bake/water_falls.py). Needs a bake; heights.json `falls` says whether it held.

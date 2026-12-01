---
id: "MAPEDIT.1192"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d105a90852db0b0a6378cb5f99b539d3"
requested_at: "2026-11-25T22:41:16Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1192 — same ridge as south passes the road here, but the road passes through a NARROW cleft. all missing

## Request and captured context

```json
{
  "context": {
    "current_room": "5874",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5874"
  },
  "created_at": "2026-11-25T22:41:16Z",
  "description": "same ridge as south passes the road here, but the road passes through a NARROW cleft. all missing",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "d105a90852db0b0a6378cb5f99b539d3",
  "rooms": [
    {
      "authored": {
        "centre": [
          336,
          -81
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
          336,
          -81,
          1.60071337223053
        ]
      },
      "key": "mume:117840",
      "map_id": "5874",
      "mmapper_cell": [
        336,
        -81,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:41:21.921Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-30 laptop batch, mapedit/ridges-hills-1130): partly helped by the same batch (HS.810 raises Rugged Hills 5931, the ridge's south-west arm, at least 6 over the road; HS.811 keeps the road level through the notch at 5873). A NARROW cleft at 5874 itself needs a land shape: walls on both hands of the road inside the cell, where the ridge runs south-west to north-east across it. North of 5874 lies Narrow Canyon 5870 (a canyon pit), so no height statement can set the road into a ridge on that side; it needs the crest/ridge land track (a crest laid diagonally through a road cell, cut by a cleft). Left open.

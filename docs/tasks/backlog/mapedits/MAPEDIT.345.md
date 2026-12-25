---
id: "MAPEDIT.345"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "09c3ac09abc935c68797908c8a1075fd"
requested_at: "2026-11-07T00:19:23Z"
covered_by: "FIX.375"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 adcce3ca4768fdaf the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
closed: "2026-12-25"
superseded_by: "MAPEDIT.1533"
---

# MAPEDIT.345 — exits S and N look open and approachable. Why?

## Request and captured context

```json
{
  "context": {
    "current_room": "117097",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117097"
  },
  "created_at": "2026-11-07T00:19:23Z",
  "description": "exits S and N look open and approachable. Why?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "09c3ac09abc935c68797908c8a1075fd",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
          -78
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
          212,
          -78,
          1.09375
        ]
      },
      "key": "mume:9090033",
      "map_id": "117097",
      "mmapper_cell": [
        212,
        -78,
        0
      ],
      "name": "Old East Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:19:29.220Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.375.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.375 (open); stays open until that fix lands.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o345): north is a dry-stone block line with thicket (40 pieces); south 117097:south|117594:north a fence with thicket (22 pieces) with gaps. For the user's look. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Audit 2026-12-20

Moved misfiled `owner: FIX.375` (status `open`) to `covered_by` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Superseded 2026-12-25 by MAPEDIT.1533

A fresh request on the same room (MAPEDIT.1533, 2026-12-25) carries its ask; the page shows the new one only (FIX.791 step 6).

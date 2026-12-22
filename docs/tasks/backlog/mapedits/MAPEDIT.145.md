---
id: "MAPEDIT.145"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.145"
owner: "unassigned"
request_id: "5fc67602f39b53ed4ab78c4b2dadb915"
requested_at: "2026-10-26T16:34:02Z"
closed: "2026-12-12"
---

# MAPEDIT.145 — there i would also say west and east are available as exits

## Request and captured context

```json
{
  "context": {
    "current_room": "118729",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118729"
  },
  "created_at": "2026-10-26T16:34:02Z",
  "description": "there i would also say west and east are available as exits",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/indemma-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5fc67602f39b53ed4ab78c4b2dadb915",
  "rooms": [
    {
      "authored": {
        "centre": [
          358.0,
          -142.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          358.0,
          -142.0,
          12.2758150100708
        ]
      },
      "key": "mume:11897318",
      "map_id": "118729",
      "mmapper_cell": [
        358,
        -142,
        0
      ],
      "name": "Cairn on a High Peak"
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

Triage 2026-11-07 (map-edit coordinator): another track's: sides.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

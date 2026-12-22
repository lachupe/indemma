---
id: "MAPEDIT.722"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9d903b6d67706ade3df79d3374753988"
requested_at: "2026-11-14T15:34:47Z"
closed: "2026-12-12"
---

# MAPEDIT.722 — this and northern rooms are gully going southward. i believe it must be more noticable

## Request and captured context

```json
{
  "context": {
    "current_room": "4317",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4317"
  },
  "created_at": "2026-11-14T15:34:47Z",
  "description": "this and northern rooms are gully going southward. i believe it must be more noticable",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9d903b6d67706ade3df79d3374753988",
  "rooms": [
    {
      "authored": {
        "centre": [
          228,
          -64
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
          228,
          -64,
          1.04874324798584
        ]
      },
      "key": "mume:12903904",
      "map_id": "4317",
      "mmapper_cell": [
        228,
        -64,
        0
      ],
      "name": "Brush-filled Gully"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T15:34:53.116Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Diagnosis 2026-11-14 (batch mreq-1114, branch mapedit/batch-mreq-1114)

Needs code (height stage), not hand data. Brush-filled Gully 4317 (228,-64) is read as a gully (landform gully, elevation sunken, relief.drop scarp to the south) and the cleft feature is drawn, but its floor is 4.8 between 8.8 (4318, west) and 11.3 (4316, east) and falls to -0.3 at 3486 in the marsh south, and the room's sides are drawn FSFS, with the "gorge south" side disagreeing (drawn as F): the walls are shallow slopes, so the gully does not read. Suggested fix: the gully landform should cut steeper walls (C or T faces) along its length and the south gorge side must be drawn as a gorge, not F; the same landform pass as MAPEDIT.720/721. Left open.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: fcee58187 (2026-11-14) names it; branch mapedit/batch-mreq-1114 gone; nothing reopened it (ticket cleanup 2026-12-01)
- the branch field was: mapedit/batch-mreq-1114

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

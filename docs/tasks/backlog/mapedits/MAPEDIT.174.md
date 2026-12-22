---
id: "MAPEDIT.174"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f3aa6b041eb314048c85064c913a8aa9"
requested_at: "2026-10-31T11:45:02Z"
closed: "2026-12-12"
---

# MAPEDIT.174 — stalagmites here are carved into statues, see descs

## Request and captured context

```json
{
  "context": {
    "current_room": "22",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "22"
  },
  "created_at": "2026-10-31T11:45:02Z",
  "description": "stalagmites here are carved into statues, see descs",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f3aa6b041eb314048c85064c913a8aa9",
  "rooms": [
    {
      "authored": {
        "centre": [
          31.0,
          -40.0
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          31.0,
          -40.0,
          -2.0
        ]
      },
      "key": "fp:f48e29b6fb9d",
      "map_id": "22",
      "mmapper_cell": [
        31,
        -36,
        0
      ],
      "name": "Felak Mahal"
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

## Batch 2026-10-31

Props: FEAT.61 (Blue Mountains props).

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.61.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

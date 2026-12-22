---
id: "MAPEDIT.399"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "631b4e8d1272405e85e24d4e2a859c0e"
requested_at: "2026-11-07T01:05:55Z"
closed: "2026-12-12"
---

# MAPEDIT.399 — chimney again

## Request and captured context

```json
{
  "context": {
    "current_room": "12077",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12077"
  },
  "created_at": "2026-11-07T01:05:55Z",
  "description": "chimney again",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "631b4e8d1272405e85e24d4e2a859c0e",
  "rooms": [
    {
      "authored": {
        "centre": [
          252,
          -162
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
          252,
          -162,
          0.604407250881195
        ]
      },
      "key": "mume:10706692",
      "map_id": "12077",
      "mmapper_cell": [
        252,
        -162,
        0
      ],
      "name": "By the Neglected Cottage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:17:23.080Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.374.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.374 (open); stays open until that fix lands.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Done on main: 695b37b97 (2026-11-07, after this request) keeps Durin's Chimney's tower to Moria (data/props/rules.json `regions`, tests/test_props_bake.py Regions). The props layer on main gives By the Neglected Cottage 12077 one prop, a vine on the cottage wall; no chimney_tower anywhere outside Moria (data/overlays/props.json.gz). Staged shots for a picture.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: done on main, see the worker note 2026-12-01

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

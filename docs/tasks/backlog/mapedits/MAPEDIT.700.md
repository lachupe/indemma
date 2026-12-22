---
id: "MAPEDIT.700"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2b10a83d918b4ba84494240305d017e5"
requested_at: "2026-11-13T21:40:22Z"
superseded_by: "MAPEDIT.745"
closed: "2026-12-21"
---

# MAPEDIT.700 — there is no exit north!

## Request and captured context

```json
{
  "context": {
    "current_room": "5443",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5443"
  },
  "created_at": "2026-11-13T21:40:22Z",
  "description": "there is no exit north!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2b10a83d918b4ba84494240305d017e5",
  "rooms": [
    {
      "authored": {
        "centre": [
          290.0,
          -80.0
        ],
        "frame": "space:a-hollow-ridge",
        "size": [
          1.0,
          1.0
        ],
        "storey": -3
      },
      "display": {
        "frame": "",
        "position": [
          293.0,
          -82.0,
          0.2237608730793
        ]
      },
      "key": "fp:183a62651905",
      "map_id": "5443",
      "mmapper_cell": [
        290,
        -87,
        0
      ],
      "name": "A Small River"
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

Triage 2026-11-14 (arch): put back, game code: A Small River 5443 has its only way east; its north side, onto A Small River 5444 (no way between them), is drawn open, the river running on. The class FIX.496 (a side drawn open where the room has no exit) closes it; 5443 also lies in the stoor village (batch 6). Status open.

## Walls worker 2026-11-22 (fix/miniature-walls)

Same edge as MAPEDIT.750 (5443 north, water on both sides): see the water note there. Pictures: ../storage/tmp/walls/before1..3 (arch).

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: a side drawn open where the room has no exit is FIX.496 / FIX.375; 5443 north is water on both sides (the user's answer of 2026-11-22: connections across water stay open).


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Not a hand edit: the north side of A Small River 5443 (no exit, water on both sides) belongs to block B4 (docs/tasks/blocks/BLOCKS.md, open-land sides with no exit; one-rule fix "water beyond a no-exit side draws its shore"), with MAPEDIT.750 on the same edge. Left for the Caves session.

## Superseded 2026-12-21 by MAPEDIT.745

The same edge, 5443 north and 5444 south. Audit 2026-12-21, reviewed by Fable.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.375 covers it; this place is in its note of 2026-12-21.

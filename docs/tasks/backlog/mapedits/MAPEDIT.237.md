---
id: "MAPEDIT.237"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1cc6312804d988d863294094da7c4120"
requested_at: "2026-10-31T22:49:22Z"
closed: "2026-12-12"
---

# MAPEDIT.237 — the boat prop here should be in the water, not on the pier

## Request and captured context

```json
{
  "context": {
    "current_room": "1664",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1664"
  },
  "created_at": "2026-10-31T22:49:22Z",
  "description": "the boat prop here should be in the water, not on the pier",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1cc6312804d988d863294094da7c4120",
  "rooms": [
    {
      "authored": {
        "centre": [
          40.0,
          -82.0
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          40.0,
          -82.0,
          0.0
        ]
      },
      "key": "mume:1008892",
      "map_id": "1664",
      "mmapper_cell": [
        40,
        -82,
        0
      ],
      "name": "Fish Quay"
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

## Batch 2026-11-01

Not geometry: routed to FEAT.175 (boats in the water). See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.175.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: boats in the water are FEAT.175 (a prop kind and its water placement).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

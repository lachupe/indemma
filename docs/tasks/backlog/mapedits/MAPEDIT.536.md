---
id: "MAPEDIT.536"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "68fc86f5dbaf88ec8ccdce8215bebec9"
requested_at: "2026-11-09T22:49:28Z"
closed: "2026-12-12"
---

# MAPEDIT.536 — descriptions states this and surrounding rooms are cobblestone streets, but they are rendered as dir

## Request and captured context

```json
{
  "context": {
    "current_room": "13308",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13308"
  },
  "created_at": "2026-11-09T22:49:28Z",
  "description": "descriptions states this and surrounding rooms are cobblestone streets, but they are rendered as dirt roads. Why?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "68fc86f5dbaf88ec8ccdce8215bebec9",
  "rooms": [
    {
      "authored": {
        "centre": [
          292.0,
          -196.0
        ],
        "frame": "space:ost-in-edhil",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:ost-in-edhil",
        "position": [
          292.0,
          -196.0,
          0.0
        ]
      },
      "key": "mume:14634904",
      "map_id": "13308",
      "mmapper_cell": [
        292,
        -196,
        0
      ],
      "name": "Cobblestone Street"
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

## Fable review note, 2026-11-11

Re-owned to P2.2 as FIX.444: no bake stage reads the stated floor (`cobbles`), so the streets paint as dirt; not a map edit. Source: storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md finding 8.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: no bake stage reads the stated floor `cobbles` (FIX.444).

Worker me-1201d, 2026-12-01 (branch mapedit/places-other-1201): block B9 (materials from the words: the stated floor `cobbles` is read by no bake stage, FIX.444); not a hand edit, left for the Caves session's B9 work.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

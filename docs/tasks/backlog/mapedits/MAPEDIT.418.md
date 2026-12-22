---
id: "MAPEDIT.418"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a1f13d5e9b1db373d7679c7f63222df0"
requested_at: "2026-11-07T01:23:26Z"
closed: "2026-12-12"
---

# MAPEDIT.418 — remove this small houses

## Request and captured context

```json
{
  "context": {
    "current_room": "11519",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11519"
  },
  "created_at": "2026-11-07T01:23:26Z",
  "description": "remove this small houses",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a1f13d5e9b1db373d7679c7f63222df0",
  "rooms": [
    {
      "authored": {
        "centre": [
          210,
          -194
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          210,
          -194,
          0
        ]
      },
      "key": "mume:3439159",
      "map_id": "11519",
      "mmapper_cell": [
        210,
        -194,
        0
      ],
      "name": "Shadows' Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:38:40.959Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): OPEN: what draws the small houses is not clear without a picture; no spec line. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: the small houses in a town's free cells are FEAT.116 (drop the small cottages from cities, house models sized for our rooms); in Shadows' Street 11519 they are the town layout's, not a suppressible prop.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

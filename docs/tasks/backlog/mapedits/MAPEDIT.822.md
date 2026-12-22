---
id: "MAPEDIT.822"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6183bf7193a41fe8fbb703d09aac115a"
requested_at: "2026-11-15T01:01:09Z"
closed: "2026-12-12"
---

# MAPEDIT.822 — where is exit S wall?

## Request and captured context

```json
{
  "context": {
    "current_room": "11566",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11566"
  },
  "created_at": "2026-11-15T01:01:09Z",
  "description": "where is exit S wall?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6183bf7193a41fe8fbb703d09aac115a",
  "rooms": [
    {
      "authored": {
        "centre": [
          210.25,
          -190
        ],
        "frame": "space:tharbad",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          210,
          -190,
          0
        ]
      },
      "key": "mume:7515738",
      "map_id": "11566",
      "mmapper_cell": [
        210,
        -190,
        0
      ],
      "name": "The Mail Office"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:01:15.184Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Look 2026-11-22 (walls worker, current main 52f6d13ec, off-screen capture)

Already fixed on main by earlier landings: 11566's south wall stands with its door (o822). Pictures: ../storage/tmp/walls (arch)/before1, before2. No change on fix/miniature-walls; for the verifier's and the user's look.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): already on main: the walls worker's look of 2026-11-22 found 11566's south wall standing with its door; no new edit.
Capture rooms: 11566

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: already on main per the walls worker look 2026-11-22 (o822); pictures to confirm

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

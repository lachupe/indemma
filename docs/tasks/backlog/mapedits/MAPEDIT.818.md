---
id: "MAPEDIT.818"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e33e3a9517c5e7fb56bc1d8f199b4e83"
requested_at: "2026-11-15T00:59:09Z"
closed: "2026-12-12"
---

# MAPEDIT.818 — there are holes in the western walls here and in room 1n

## Request and captured context

```json
{
  "context": {
    "current_room": "11511",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11511"
  },
  "created_at": "2026-11-15T00:59:09Z",
  "description": "there are holes in the western walls here and in room 1n",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e33e3a9517c5e7fb56bc1d8f199b4e83",
  "rooms": [
    {
      "authored": {
        "centre": [
          210,
          -195.25
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          210,
          -195,
          0
        ]
      },
      "key": "mume:15847432",
      "map_id": "11511",
      "mmapper_cell": [
        210,
        -196,
        0
      ],
      "name": "Shadows' Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:59:14.598Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (s818, o818): 11511 west is the Tharbad town wall, solid in the side view. For the user's look. Pictures: ../storage/tmp/walls/before1..3 (arch).

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): no edit: the walls worker's look of 2026-11-22 (s818, o818) found 11511's west the Tharbad town wall, solid in the side view on main.
Capture rooms: 11511 11510

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: closed on main per the walls worker look 2026-11-22 (o818); pictures to confirm

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

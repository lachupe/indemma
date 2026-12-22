---
id: "MAPEDIT.422"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "01b8b9aaf1701b31ce2c5cd3833bf485"
requested_at: "2026-11-07T01:29:38Z"
closed: "2026-12-16"
---

# MAPEDIT.422 — soimehow again durins chimney

## Request and captured context

```json
{
  "context": {
    "current_room": "11541",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11541"
  },
  "created_at": "2026-11-07T01:29:38Z",
  "description": "soimehow again durins chimney",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "01b8b9aaf1701b31ce2c5cd3833bf485",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -188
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
          214,
          -188,
          0
        ]
      },
      "key": "mume:1220725",
      "map_id": "11541",
      "mmapper_cell": [
        214,
        -188,
        0
      ],
      "name": "The Old Tower Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:31:02.001Z"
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

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: closed as stale. Nothing matching found on main (walls, surfaces and layout were rewritten since the request); a fresh report with a picture opens a fresh ticket.

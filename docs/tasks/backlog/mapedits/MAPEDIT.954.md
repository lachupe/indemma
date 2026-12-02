---
id: "MAPEDIT.954"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0d9bdc7f3dff22ae80b55f550356ea24"
requested_at: "2026-11-17T21:25:06Z"
---

# MAPEDIT.954 — the city walls here also have a gap between the room and the wall. THis is nopt bad per se, but it l

## Request and captured context

```json
{
  "context": {
    "current_room": "11540",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11540"
  },
  "created_at": "2026-11-17T21:25:06Z",
  "description": "the city walls here also have a gap between the room and the wall. THis is nopt bad per se, but it leaves a gap",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0d9bdc7f3dff22ae80b55f550356ea24",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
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
          213,
          -188,
          0
        ]
      },
      "key": "mume:4217921",
      "map_id": "11540",
      "mmapper_cell": [
        213,
        -188,
        0
      ],
      "name": "Before the North Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T21:25:11.440Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

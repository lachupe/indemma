---
id: "MAPEDIT.483"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a3ad2329c45112315e1a7e08ea2dc0c2"
requested_at: "2026-11-07T17:19:12Z"
---

# MAPEDIT.483 — also drowning in grey crap, as does the room to the east

## Request and captured context

```json
{
  "context": {
    "current_room": "11546",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11546"
  },
  "created_at": "2026-11-07T17:19:12Z",
  "description": "also drowning in grey crap, as does the room to the east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a3ad2329c45112315e1a7e08ea2dc0c2",
  "rooms": [
    {
      "authored": {
        "centre": [
          209.0,
          -188.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          209.0,
          -188.0,
          0.0
        ]
      },
      "key": "mume:9306524",
      "map_id": "11546",
      "mmapper_cell": [
        208,
        -188,
        0
      ],
      "name": "Northwest Corner of the Wall"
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

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

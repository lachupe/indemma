---
id: "MAPEDIT.988"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c26d9b3ea66f5db320316b2ee2d441c5"
requested_at: "2026-11-18T21:41:38Z"
closed: "2026-12-12"
---

# MAPEDIT.988 — this bridge has to have north exit too

## Request and captured context

```json
{
  "context": {
    "current_room": "37894",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "37894"
  },
  "created_at": "2026-11-18T21:41:38Z",
  "description": "this bridge has to have north exit too",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c26d9b3ea66f5db320316b2ee2d441c5",
  "rooms": [
    {
      "authored": {
        "centre": [
          118,
          -208
        ],
        "frame": "space:moria",
        "size": [
          1,
          1
        ],
        "storey": -6
      },
      "display": {
        "frame": "space:moria",
        "position": [
          118,
          -208,
          -6
        ]
      },
      "key": "mume:7810462",
      "map_id": "37894",
      "mmapper_cell": [
        103,
        -237,
        0
      ],
      "name": "Durin's Chimney"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T21:41:43.812Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Cause is a rule, filed as FIX.752: as MAPEDIT.987 (north onto the ledge 37895). Left open for FIX.752.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

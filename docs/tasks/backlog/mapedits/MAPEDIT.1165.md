---
id: "MAPEDIT.1165"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "363ff5988ec6386be16fc257c967474e"
requested_at: "2026-11-23T00:19:44Z"
closed: "2026-12-02"
---

# MAPEDIT.1165 — the exit down is actually located 1e of me

## Request and captured context

```json
{
  "context": {
    "current_room": "111885",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111885"
  },
  "created_at": "2026-11-23T00:19:44Z",
  "description": "the exit down is actually located 1e of me",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "363ff5988ec6386be16fc257c967474e",
  "rooms": [
    {
      "authored": {
        "centre": [
          590,
          -63
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          590,
          -63,
          2.64266300201416
        ]
      },
      "key": "mume:9037758",
      "map_id": "111885",
      "mmapper_cell": [
        590,
        -63,
        0
      ],
      "name": "Hilly Forests of the Emyn-nu-Fuin"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-23T09:35:30.985Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Track: FEAT.272 (ways up and down, 2026-11-29)

## Acceptance 2026-12-01: done

The user's words (tools/accept.py, 2026-12-01-2351.json):

> closing as duplicate, the room is not moved yet

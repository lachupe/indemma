---
id: "MAPEDIT.935"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "29eec1c50c4287fd3a3c7c83fea74ce7"
requested_at: "2026-11-17T15:01:29Z"
landed: "9785608c9fbf 2026-12-10"
asked_user: "2026-12-16 9785608c9fbf 7624323cce09c5c8 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# MAPEDIT.935 — the rocks at the border of the river all along look like sides that block movement. But the river is

## Request and captured context

```json
{
  "context": {
    "current_room": "2738",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2738"
  },
  "created_at": "2026-11-17T15:01:29Z",
  "description": "the rocks at the border of the river all along look like sides that block movement. But the river is completelly open. Possibly, if the descriptions put the rocks here, we need to make them much smaller and more sparse.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "29eec1c50c4287fd3a3c7c83fea74ce7",
  "rooms": [
    {
      "authored": {
        "centre": [
          184,
          -75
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
          184,
          -75,
          0.643469750881195
        ]
      },
      "key": "mume:3358003",
      "map_id": "2738",
      "mmapper_cell": [
        184,
        -75,
        0
      ],
      "name": "Bridgefields"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T15:01:34.896Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Fixed 2026-12-10

fix/hunt-1210 (landed in pkg17b, 763dcacc8d): a way between water and land is an open way, not a barred ford (bake/edges/kinds.py way_kind_of), so no stone or reed course is laid across a river crossing (sides cause C).

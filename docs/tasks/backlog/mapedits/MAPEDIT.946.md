---
id: "MAPEDIT.946"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3e399aa2b61be9750e40e69f021015f7"
requested_at: "2026-11-17T20:31:21Z"
closed: "2026-12-12"
---

# MAPEDIT.946 — the gate south needs to get proper palisade gate

## Request and captured context

```json
{
  "context": {
    "current_room": "12855",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12855"
  },
  "created_at": "2026-11-17T20:31:21Z",
  "description": "the gate south needs to get proper palisade gate",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3e399aa2b61be9750e40e69f021015f7",
  "rooms": [
    {
      "authored": {
        "centre": [
          309,
          -191
        ],
        "frame": "space:a-small-encampment",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-small-encampment",
        "position": [
          309,
          -191,
          0
        ]
      },
      "key": "mume:6572603",
      "map_id": "12855",
      "mmapper_cell": [
        309,
        -191,
        0
      ],
      "name": "A Small Encampment"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T20:31:27.122Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Picture check 2026-12-11

Room 12855, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b3/MAPEDIT.573/12855-play-east.png (one orbit view, laptop).

Verdict: retake. South gate not clearly shown in this east view; need a close view of the south palisade gate.

Missing view: South gate not clearly shown in this east view; need a close view of the south palisade gate.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture. Model wish entered in docs/model-requests.md with this ticket number, room and explanation.

Picture check verdict at the time: retake (South gate not clearly shown in this east view; need a close view of the south palisade gate.)

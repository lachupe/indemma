---
id: "MAPEDIT.1096"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9822bb06ff157ca3932a7210691bca2b"
requested_at: "2026-11-19T01:33:29Z"
closed: "2026-12-12"
---

# MAPEDIT.1096 — barricade to the west

## Request and captured context

```json
{
  "context": {
    "current_room": "111837",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111837"
  },
  "created_at": "2026-11-19T01:33:29Z",
  "description": "barricade to the west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9822bb06ff157ca3932a7210691bca2b",
  "rooms": [
    {
      "authored": {
        "centre": [
          600,
          -85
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
          600,
          -85,
          1.54679012298584
        ]
      },
      "key": "mume:1391571",
      "map_id": "111837",
      "mmapper_cell": [
        600,
        -85,
        0
      ],
      "name": "Obstruction in the Old Forest Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:33:35.197Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): needs the user: 111837's words put the obstruction south ("the way to the south ends blocked", the only exit is east); the request puts it west. Which side is meant?

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open. (The question is under `## Question for the user`.)

## Answer 2026-12-08

The question: 111837's west side is already drawn as rock and its words' log pile is south (drawn as the forest's growth); should the log pile itself be laid on the west side as a barricade of logs (as MAPEDIT.1073 now puts 111298's obstruction east, the two ends of the blocked road facing each other)?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> I think this may be closed

## Closed 2026-12-11 (mapedit close pass)

The user's answer of 2026-12-08 above: 'I think this may be closed'. Closed on the user's word.

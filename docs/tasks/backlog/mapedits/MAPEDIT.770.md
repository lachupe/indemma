---
id: "MAPEDIT.770"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "58cad28c01587826bad7ad5a888d8541"
requested_at: "2026-11-14T18:44:49Z"
closed: "2026-12-12"
---

# MAPEDIT.770 — south exit here is blocked

## Request and captured context

```json
{
  "context": {
    "current_room": "120584",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120584"
  },
  "created_at": "2026-11-14T18:44:49Z",
  "description": "south exit here is blocked",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "58cad28c01587826bad7ad5a888d8541",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
          -105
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
          215,
          -105,
          2.42781925201416
        ]
      },
      "key": "mume:8689817",
      "map_id": "120584",
      "mmapper_cell": [
        215,
        -105,
        0
      ],
      "name": "Hills before a Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:45:04.572Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o810): 120584 south is rocks and thicket (38 pieces); reads mostly closed from orbit. For the user's look. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

The map export gives Hills before a Gate 120584 no south exit (north to 120582, the gate east to 120585, west to 120600); edges.json draws its south (to Rising Hill 120596) closed, so nothing to change by hand. If the user meant the side looks badly blocked, that is block B4.

(The question is under `## Question for the user`.)

## Answer 2026-12-08

The question: The map has no south exit at 120584 - does the game show a way south here today (then the map lacks it), or should the closed south look different? See also (ticket cleanup 2026-12-01): MAPEDIT.810 (exit south must be blocked; at gate). Same room, related ask: the verifier judges them together.

The user's words (tools/accept.py, 2026-12-08-2309.json):

> Yes, this is my wierd way of saying - there is no exit south, so it should be blocked by some side, or cliff etc. And in fact - it is, so close the ticket

## Closed 2026-12-11 (mapedit close pass)

The user's answer of 2026-12-08 above: south of Hills before a Gate 120584 is already blocked by a side, 'so close the ticket'. Closed on the user's word.

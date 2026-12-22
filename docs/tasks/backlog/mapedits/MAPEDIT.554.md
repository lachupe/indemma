---
id: "MAPEDIT.554"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c5ee55c70ef12504cfe134c636078579"
requested_at: "2026-11-09T23:10:10Z"
closed: "2026-11-14"
---

# MAPEDIT.554 — all rooms here west up etc up to one way out are an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "109572",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109572"
  },
  "created_at": "2026-11-09T23:10:10Z",
  "description": "all rooms here west up etc up to one way out are an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c5ee55c70ef12504cfe134c636078579",
  "rooms": [
    {
      "authored": {
        "centre": [
          354.0,
          -161.0
        ],
        "frame": "space:crown-of-a-fort",
        "size": [
          1.0,
          1.0
        ],
        "storey": -3
      },
      "display": {
        "frame": "",
        "position": [
          349.0,
          -160.0,
          4.63654899597168
        ]
      },
      "key": "mume:14440186",
      "map_id": "109572",
      "mmapper_cell": [
        355,
        -163,
        0
      ],
      "name": "Deformed Rock Tunnel"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending. Covered by batch B4 (MAPEDIT.553, branch mapedit/rocks-b4): the rooms are B4's space:concealed-fort-in-the-rock; nothing in B5's spec. Stays open until B4 lands.

Covered by B4, landed on main 6552c3dc2 (2026-11-11): its rooms, 109572 up to the one way out (109573, 109574, 109581, 109583, the Small Ledge 109584), are space:concealed-fort-in-the-rock (MAPEDIT.553), entered by 14720 down. Undo: MAPEDIT.553's.

---
id: "MAPEDIT.917"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6ddbd4f706fb18c98d3164dc1c056803"
requested_at: "2026-11-17T14:14:25Z"
closed: "2026-11-27"
---

# MAPEDIT.917 — also the walls are hanging in the air, because there is see below, no ground

## Request and captured context

```json
{
  "context": {
    "current_room": "1666",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1666"
  },
  "created_at": "2026-11-17T14:14:25Z",
  "description": "also the walls are hanging in the air, because there is see below, no ground",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6ddbd4f706fb18c98d3164dc1c056803",
  "rooms": [
    {
      "authored": {
        "centre": [
          42,
          -82
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          42,
          -82,
          0
        ]
      },
      "key": "mume:8640173",
      "map_id": "1666",
      "mmapper_cell": [
        42,
        -82,
        0
      ],
      "name": "Spider Garden"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:14:30.599Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Fix 2026-11-25 (branch fix/solo-batch-1, with FIX.545 part 1; decided alone, the user away)

The hanging walls were the city ring's run along the water's edge north of the Spider Garden, over the sea. With FIX.545's
open-shore rule (bake/city_ring.py open_shore()) the ring stands on Harlond's land sides only and the garden's gulf side is
open quay. Picture (preview bake): `<storage>/solo1-shots/r2/1666-play.png`.

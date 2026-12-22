---
id: "MAPEDIT.670"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "71812200e4f9c3ae161bd82cc0d3fc53"
requested_at: "2026-11-13T21:03:47Z"
closed: "2026-11-14"
---

# MAPEDIT.670 — all this rooms, named south downs, seems to be sandy dunes

## Request and captured context

```json
{
  "context": {
    "current_room": "4580",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4580"
  },
  "created_at": "2026-11-13T21:03:47Z",
  "description": "all this rooms, named south downs, seems to be sandy dunes",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "71812200e4f9c3ae161bd82cc0d3fc53",
  "rooms": [
    {
      "authored": {
        "centre": [
          240.0,
          -81.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          240.0,
          -81.0,
          1.07591712474823
        ]
      },
      "key": "mume:1935433",
      "map_id": "4580",
      "mmapper_cell": [
        240,
        -81,
        0
      ],
      "name": "The South Downs"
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

## Outcome 2026-11-14 (batch 4 Old East Road, branch mapedit/batch4-east-road)

Fixed in the relief, partly in the look (hand land). The South Downs rooms (4578-4580, 4595, 99417-99418, floors about 1.1) stood on a flat sand plain with nothing south of them; hand summits LH.55-LH.59 raise the empty cells south of them (237-242, -82) to about 1.6-1.8 with two lower swells further south (LH.58-59, about 1.2-1.1), so the downs read as hills. The sand ground colour is NOT changed: the rooms' own words say sand ("Pale yellowish white sand covers these downs", "sandy hillplains") and words decide the look; if the user still wants it grassy, that is a ground-cover decision for the readings (a user's word, not a hand summit). Undo: drop LH.55-LH.59 from data/overlays/land_hand.json and bake again. Visual acceptance: pending (no captures or bake taken; hand land shows only after the next bake).

---
id: "MAPEDIT.146"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.146"
owner: "unassigned"
request_id: "531b09783ed4409d02cd40189b12a879"
requested_at: "2026-10-26T16:36:07Z"
closed: "2026-11-02"
---

# MAPEDIT.146 — we need L formed bridges. This is one of the use cases

## Request and captured context

```json
{
  "context": {
    "current_room": "118677",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118677"
  },
  "created_at": "2026-10-26T16:36:07Z",
  "description": "we need L formed bridges. This is one of the use cases",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "531b09783ed4409d02cd40189b12a879",
  "rooms": [
    {
      "authored": {
        "centre": [
          338.0,
          -138.0
        ],
        "frame": "space:the-ancient-broken-road-2",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-ancient-broken-road-2",
        "position": [
          338.0,
          -138.0,
          0.0
        ]
      },
      "key": "mume:14414370",
      "map_id": "118677",
      "mmapper_cell": [
        338,
        -138,
        0
      ],
      "name": "Bridge over a Pool of Darkness"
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

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): needs-verification; FEAT.124 L-bridges landed 10-27

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.

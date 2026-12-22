---
id: "MAPEDIT.1161"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5b7f4d5a4cc73a9803341d80d75c32e5"
requested_at: "2026-11-23T00:14:53Z"
closed: "2026-12-02"
---

# MAPEDIT.1161 — and this should be a hilltop

## Request and captured context

```json
{
  "context": {
    "current_room": "111681",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111681"
  },
  "created_at": "2026-11-23T00:14:53Z",
  "description": "and this should be a hilltop",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5b7f4d5a4cc73a9803341d80d75c32e5",
  "rooms": [
    {
      "authored": {
        "centre": [
          599,
          -70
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
          599,
          -70,
          4.62975549697876
        ]
      },
      "key": "mume:14521546",
      "map_id": "111681",
      "mmapper_cell": [
        599,
        -70,
        0
      ],
      "name": "Isolated Hilltop"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-23T00:14:59.062Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Triage (2026-11-23)

Category: A. Emyn-nu-Fuin land and layout (route: the Emyn session, on top of MAPEDIT.1148)
Note: land reading: a hilltop; judge together with 1160

## Outcome (2026-11-23)

Branch mapedit/emyn-terrain: 111681 at 22.0, above all four neighbours. 23.0 turned its walkable north exit into a cliff in the trial, so it stays at 22.0. Undo: delete its height statement.

Not staged (2026-11-30 laptop batch, mapedit/ridges-hills-1130): already on main (HS.755, held in the bake of 2026-11-29: Isolated Hilltop 111681 at 22.0, over all four neighbours). Nothing new to do in this batch; waits for the user's look.

## Acceptance 2026-12-01: done

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Well, strill not quite top

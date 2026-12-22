---
id: "MAPEDIT.705"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "694d84accc1ae7469e56d065a96785a0"
requested_at: "2026-11-13T21:47:24Z"
closed: "2026-12-12"
---

# MAPEDIT.705 — where is my steep cliff to the west??

## Request and captured context

```json
{
  "context": {
    "current_room": "5557",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5557"
  },
  "created_at": "2026-11-13T21:47:24Z",
  "description": "where is my steep cliff to the west??",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "694d84accc1ae7469e56d065a96785a0",
  "rooms": [
    {
      "authored": {
        "centre": [
          321.0,
          -73.0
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
          321.0,
          -73.0,
          0.650043487548828
        ]
      },
      "key": "mume:10284098",
      "map_id": "5557",
      "mmapper_cell": [
        321,
        -73,
        0
      ],
      "name": "The Mitheithel"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The Mitheithel 5557's west side ("well protected behind the river and by a steep cliff, lies an old ruined fortress") is a hand cliff side line (data/overlays/sides_hand.json mapedit1119-mitheithel-west-cliff). Undo: delete that line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> This room is UNDER the castle atm

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

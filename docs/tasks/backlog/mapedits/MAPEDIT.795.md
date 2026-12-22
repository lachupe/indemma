---
id: "MAPEDIT.795"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "be59404c5e2926111dc4de0a89382e10"
requested_at: "2026-11-14T23:59:12Z"
superseded_by: "MAPEDIT.1119"
closed: "2026-12-02"
---

# MAPEDIT.795 — this room HAS TO BE ON THE SOUTH SIDE OF THE WATER

## Request and captured context

```json
{
  "context": {
    "current_room": "8469",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8469"
  },
  "created_at": "2026-11-14T23:59:12Z",
  "description": "this room HAS TO BE ON THE SOUTH SIDE OF THE WATER",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "be59404c5e2926111dc4de0a89382e10",
  "rooms": [
    {
      "authored": {
        "centre": [
          457,
          -52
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
          457,
          -52,
          19.8777179718018
        ]
      },
      "key": "mume:14209402",
      "map_id": "8469",
      "mmapper_cell": [
        455,
        -53,
        0
      ],
      "name": "Above a Waterfall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:59:17.215Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker note (batch mapedit-1115, 2026-11-15): Not done: see MAPEDIT.794; moving Above a Waterfall 8469 to the south side of the water moves the river course RV.1 and the Sparkling Spring 8470.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Left 2026-11-19: not done in the pack. The user's word is clear (8469 Above a Waterfall south of the water), but it moves three things together: the stream RV.1 (rivers_hand.json) from A Sparkling Spring 8470 east past 8469's NORTH side and over the fall, 8469 and 8470 a row south of the water, and the pool of Bottom of the Waterfall 8467 ("a path leading up the rocks on the south side of the waterfall") under the fall with a larger cell (794); with MAPEDIT.36/74/75's moved rows around it. Needs its own worker with bake pictures.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> still north, added extra details in a new ticket

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.791 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Superseded 2026-12-02 by MAPEDIT.1119

The same ask (8469 Above a Waterfall one west of 8467). It was left 'not done' in pack-1119; MAPEDIT.794 was then closed as done although nothing was done (FIX.791). MAPEDIT.1119 carries it, landed 926753752.

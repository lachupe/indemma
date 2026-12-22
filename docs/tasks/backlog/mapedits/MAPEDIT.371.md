---
id: "MAPEDIT.371"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "073bf6e888487c12b933d346105191be"
requested_at: "2026-11-07T00:45:58Z"
closed: "2026-11-15"
---

# MAPEDIT.371 — dune?? this room claims to be a dune slack?

## Request and captured context

```json
{
  "context": {
    "current_room": "121484",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "121484"
  },
  "created_at": "2026-11-07T00:45:58Z",
  "description": "dune?? this room claims to be a dune slack?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "073bf6e888487c12b933d346105191be",
  "rooms": [
    {
      "authored": {
        "centre": [
          214,
          -116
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
          214,
          -116,
          3.38994574546814
        ]
      },
      "key": "mume:1598464",
      "map_id": "121484",
      "mmapper_cell": [
        214,
        -116,
        0
      ],
      "name": "Thistle-covered Dune Slack"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:46:04.196Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: question for the user (docs/tasks/mapedit-batches-2026-11-07.md); no batch yet.

User answer 2026-11-07: "Yes, dunes". Outcome: batch A drew room 121484 with a sandy floor (materials.floor sand) and sand ground cover in patches, from its own words (neighbours are thistle patch and moor, no dune words). The A trial's captures show no change: the cover and floor are read from the baked world, so the look needs the found refresh and release bake; checked on main after the landing 557b53e1a (see the batch A hand-over). Low grassy hummocks need landform, left to the Greenway landform trial. Undo: drop the room line from tools/place_by_hand/hand_20261107_greenway.json and re-apply. Visual acceptance: pending the user's look.

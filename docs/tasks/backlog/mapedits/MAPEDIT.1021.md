---
id: "MAPEDIT.1021"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House kit"
request_id: "f3cb92511d0b56aed2a2c22a74b7345d"
requested_at: "2026-11-18T23:48:17Z"
closed: "2026-11-20"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
stage: "in-progress"
branch: "mapedit/beorn-real-size-1225"
worktree: "mume3d-beorn"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-beorn", "branch": "mapedit/beorn-real-size-1225", "started": "2026-12-25T17:45:49Z"}
---

# MAPEDIT.1021 — and make this room an additional instance, otherwise the rooms wont fit. This room, room 1s and room

## Request and captured context

```json
{
  "context": {
    "current_room": "9706",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9706"
  },
  "created_at": "2026-11-18T23:48:17Z",
  "description": "and make this room an additional instance, otherwise the rooms wont fit. This room, room 1s and room 1n",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f3cb92511d0b56aed2a2c22a74b7345d",
  "rooms": [
    {
      "authored": {
        "centre": [
          509,
          -66
        ],
        "frame": "space:inside-the-farmstead",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          498,
          -63,
          2.00236964225769
        ]
      },
      "key": "fp:a03f9400f8a4",
      "map_id": "9706",
      "mmapper_cell": [
        509,
        -66,
        0
      ],
      "name": "Beorn's Hall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:48:22.392Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: the rules' miniature of the 13 farmstead rooms rejected; the farmstead an instance (space:beorns-farmstead, 10 rooms, the gate from A Belt of Tall and Very Ancient Oaks 115027), and Beorn's Hall 9706 with the Courtyard 9705 and the Veranda 103153 an instance of its own inside it (space:beorns-hall, from 9703 south and 9709 north); the Garden Path 9708 and Flowered Gardens 9709 drawn a row under the barn (MMapper had them four cells off their way north). Undo: drop the lines and apply again. Visual acceptance: pending.

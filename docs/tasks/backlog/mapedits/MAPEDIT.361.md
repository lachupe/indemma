---
id: "MAPEDIT.361"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cadca4e5fe537cb26d27a8fed4f2122d"
requested_at: "2026-11-07T00:37:14Z"
closed: "2026-11-15"
---

# MAPEDIT.361 — windmill is not this little icon in the room, it is to the east. Make it an instance and place a mod

## Request and captured context

```json
{
  "context": {
    "current_room": "120664",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120664"
  },
  "created_at": "2026-11-07T00:37:14Z",
  "description": "windmill is not this little icon in the room, it is to the east. Make it an instance and place a model if you will, do not place the windmill, if there are actual rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cadca4e5fe537cb26d27a8fed4f2122d",
  "rooms": [
    {
      "authored": {
        "centre": [
          206,
          -94
        ],
        "frame": "space:overgrown-cart-path",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:overgrown-cart-path",
        "position": [
          206,
          -94,
          0
        ]
      },
      "key": "mume:2459917",
      "map_id": "120664",
      "mmapper_cell": [
        206,
        -94,
        0
      ],
      "name": "Overgrown Cart Path"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:37:19.756Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Windmill rooms are rooms of the cart path instance (no windmill icon in 120664); a windmill model can come later. Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).

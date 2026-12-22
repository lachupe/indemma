---
id: "MAPEDIT.717"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "da330644207252212b934beff98bc768"
requested_at: "2026-11-14T10:29:55Z"
closed: "2026-11-15"
---

# MAPEDIT.717 — the exit down here for some reason uses cave arch entrance

## Request and captured context

```json
{
  "context": {
    "current_room": "117275",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117275"
  },
  "created_at": "2026-11-14T10:29:55Z",
  "description": "the exit down here for some reason uses cave arch entrance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "da330644207252212b934beff98bc768",
  "rooms": [
    {
      "authored": {
        "centre": [
          222,
          -53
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
          222,
          -53,
          1.07973849773407
        ]
      },
      "key": "mume:7650146",
      "map_id": "117275",
      "mmapper_cell": [
        222,
        -53,
        0
      ],
      "name": "Tangled Bushes"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T10:30:09.355Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-14 (batch mreq-1114, branch mapedit/batch-mreq-1114): the hidden way down from Tangled Bushes 117275 to the Entrance to a Damp Tunnel 117169 took the rule's frame "rock" (a cave arch); the tunnel is dug earth ("Strong roots binding the dirt walls and roof ... half-rotten timber supports"). A hand site row for space:dense-tangled-bushes (data/overlays/instances_hand.json) gives it an earth frame, a narrow root-and-branch hatch (kind hole, hidden, leaf branches); the ladder way at 117136 is copied as the reading gave it. Needs the next bake to show. Decided by worker, 2026-11-14. Undo: drop the row of space:dense-tangled-bushes. Visual acceptance: pending.

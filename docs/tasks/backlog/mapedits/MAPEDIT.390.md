---
id: "MAPEDIT.390"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "32b55776f74c20ad48352d4ac0f8a14d"
requested_at: "2026-11-07T00:58:19Z"
closed: "2026-11-20"
---

# MAPEDIT.390 — and this piece here should not be an instance. It fits well, may be with a little squeeze

## Request and captured context

```json
{
  "context": {
    "current_room": "11298",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11298"
  },
  "created_at": "2026-11-07T00:58:19Z",
  "description": "and this piece here should not be an instance. It fits well, may be with a little squeeze",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "32b55776f74c20ad48352d4ac0f8a14d",
  "rooms": [
    {
      "authored": {
        "centre": [
          221,
          -162
        ],
        "frame": "space:rope-bridge",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rope-bridge",
        "position": [
          221,
          -162,
          0
        ]
      },
      "key": "mume:7177054",
      "map_id": "11298",
      "mmapper_cell": [
        221,
        -162,
        0
      ],
      "name": "Entrance to a Large Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:58:24.982Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): Entrance to a Large Forest 11298 is a world room again at its cell; the rope-bridge instance is entered west from it. No squeeze needed. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> still an instance. The whole instance to the west is NOT an instance and fits well

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds since the acceptance, no edit: space:rope-bridge (Entrance to a Large Forest 11298 and the rooms west of it) is turned down by hand (state rejected, tools/place_by_hand/hand_20261107_greyflood.json, written after the 2026-11-15 acceptance), so its rooms stand in the world at their own cells. Undo: drop the state field of that entry. Visual acceptance: pending.

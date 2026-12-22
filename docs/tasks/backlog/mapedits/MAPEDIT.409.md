---
id: "MAPEDIT.409"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b31a9690f452852b8c0513c1c27cbdf7"
requested_at: "2026-11-07T01:14:18Z"
closed: "2026-11-15"
---

# MAPEDIT.409 — from here this place east is an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "99279",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99279"
  },
  "created_at": "2026-11-07T01:14:18Z",
  "description": "from here this place east is an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b31a9690f452852b8c0513c1c27cbdf7",
  "rooms": [
    {
      "authored": {
        "centre": [
          230,
          -175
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
          230,
          -175,
          1.20881450176239
        ]
      },
      "key": "mume:16421366",
      "map_id": "99279",
      "mmapper_cell": [
        230,
        -175,
        0
      ],
      "name": "At the Old Well"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:47:39.662Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome 2026-11-07 (batch mapedit-1107-barrows-greyflood, branch mapedit/1107-greyflood): the castle keep (12 rooms) an instance; the outer ward stays world. Undo: drop the line in its spec. Visual acceptance: pending.

Triage 2026-11-07: batch mapedit-1107-barrows-greyflood (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

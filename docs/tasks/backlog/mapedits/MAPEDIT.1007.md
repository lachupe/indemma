---
id: "MAPEDIT.1007"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d329c5f3af4e0ada52bcd7b53c7f78f9"
requested_at: "2026-11-18T22:47:25Z"
closed: "2026-11-20"
---

# MAPEDIT.1007 — place eastern room literally east of this one, in depression sort of

## Request and captured context

```json
{
  "context": {
    "current_room": "113892",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113892"
  },
  "created_at": "2026-11-18T22:47:25Z",
  "description": "place eastern room literally east of this one, in depression sort of",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d329c5f3af4e0ada52bcd7b53c7f78f9",
  "rooms": [
    {
      "authored": {
        "centre": [
          486,
          -136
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
          486,
          -136,
          2.30129075050354
        ]
      },
      "key": "mume:3925187",
      "map_id": "113892",
      "mmapper_cell": [
        486,
        -136,
        0
      ],
      "name": "Plain Nearing a Fault"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:47:30.682Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Fault beneath a Canopy 113967 ("a steep, rough and wide slide leads downwards to it") taken out of the Underground Stream cave (space:underground-stream-2, which it joined by its hidden door) and placed in the cell east of Plain Nearing a Fault (487,-136); the cave is entered by that hidden door north. The depression's depth is the rules' height reading. Spec hand_20261119_dol_guldur.json. Undo: drop the 113967 line and the underground-stream-2 line. Visual acceptance: pending.

## Acceptance 2026-11-20: done

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Oh, this is sooo good!

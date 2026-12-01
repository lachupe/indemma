---
id: "MAPEDIT.1088"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a87c4dad09e07680323d9d198ee6df54"
requested_at: "2026-11-19T01:23:20Z"
stage: "shots"
branch: "mapedit/pack-1119"
stage_note: "likely-fixed sweep 2026-11-27 (low): hand spec on main: mapedit_1119_emyn_nu_fuin.json; BUT stage_note: acceptance 2026-11-20: broken, see the reco"
---

# MAPEDIT.1088 — yes, this whole zone is an instance.

## Request and captured context

```json
{
  "context": {
    "current_room": "112316",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112316"
  },
  "created_at": "2026-11-19T01:23:20Z",
  "description": "yes, this whole zone is an instance.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a87c4dad09e07680323d9d198ee6df54",
  "rooms": [
    {
      "authored": {
        "centre": [
          590,
          -50
        ],
        "frame": "space:dark-cave",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dark-cave",
        "position": [
          590,
          -50,
          0
        ]
      },
      "key": "fp:04f05d710b96",
      "map_id": "112316",
      "mmapper_cell": [
        590,
        -50,
        0
      ],
      "name": "Black Granite Cavern"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:23:25.512Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Done with MAPEDIT.1087: the whole zone of Black Granite Cavern 112316 is in the one instance space:dark-cave. Spec mapedit_1119_emyn_nu_fuin.json. Undo: drop the dark-cave line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> yes, join it with the instance west

Capture rooms: 112316, 1088

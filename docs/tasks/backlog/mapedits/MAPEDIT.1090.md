---
id: "MAPEDIT.1090"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9ca0c2d6963ed74b586ae9cbcd091cb9"
requested_at: "2026-11-19T01:25:48Z"
stage: "shots"
branch: "mapedit/pack-1119"
stage_note: "likely-fixed sweep 2026-11-27 (low): hand spec on main: mapedit_1119_emyn_nu_fuin.json; BUT stage_note: acceptance 2026-11-20: broken, see the reco"
---

# MAPEDIT.1090 — north needs to be a proper instance

## Request and captured context

```json
{
  "context": {
    "current_room": "112378",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112378"
  },
  "created_at": "2026-11-19T01:25:48Z",
  "description": "north needs to be a proper instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9ca0c2d6963ed74b586ae9cbcd091cb9",
  "rooms": [
    {
      "authored": {
        "centre": [
          590,
          -71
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
          590,
          -71,
          3.72961950302124
        ]
      },
      "key": "mume:947659",
      "map_id": "112378",
      "mmapper_cell": [
        590,
        -71,
        0
      ],
      "name": "Ledge above an Outpost"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:25:53.367Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Done with MAPEDIT.1089: the way north from Ledge above an Outpost 112378 (to Slippery Slope 112379) leads into the outpost's walled-camp instance from the south side of its cell. Spec mapedit_1119_emyn_nu_fuin.json. Undo: drop the blackened-outpost line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> And not entrance N

Capture rooms: 112378, 1090

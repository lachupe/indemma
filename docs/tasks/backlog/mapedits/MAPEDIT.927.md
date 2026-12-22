---
id: "MAPEDIT.927"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ea0444bcfcda1daa09ae1aaf55696c44"
requested_at: "2026-11-17T14:25:26Z"
closed: "2026-11-20"
---

# MAPEDIT.927 — make this tower take only southern half of this room, the whole room, when doing the tower]

## Request and captured context

```json
{
  "context": {
    "current_room": "17758",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17758"
  },
  "created_at": "2026-11-17T14:25:26Z",
  "description": "make this tower take only southern half of this room, the whole room, when doing the tower]",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ea0444bcfcda1daa09ae1aaf55696c44",
  "rooms": [
    {
      "authored": {
        "centre": [
          248.75,
          -65
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          249,
          -65,
          1.34680712223053
        ]
      },
      "key": "fp:feacd7fb5387",
      "map_id": "17758",
      "mmapper_cell": [
        249,
        -65,
        0
      ],
      "name": "Old Fortress Ruins"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:25:31.380Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Moved out of the pack: done 2026-11-17 on main (f7187fe1e, hand_20261117_icons.json): An Abandoned Watchtower 17759 and Old Fortress Ruins 17758 one instance drawn as the roofless watchtower model in the south part of 17758's cell (portal 248.9,-65.2), ways in from 17760 south and 17757 west; Old Watchtower 4655 an instance with the ruined tower shell. The storey lines (17759 over 17758) wait for the next found refresh. Waits for the user's look.

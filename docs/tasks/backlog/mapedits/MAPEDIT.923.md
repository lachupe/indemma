---
id: "MAPEDIT.923"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "23c40d3ade147409b10c9c2fea7fcff5"
requested_at: "2026-11-17T14:21:53Z"
closed: "2026-11-20"
---

# MAPEDIT.923 — this is the tower. Not an icon of the tower 1N but this room IS the tower. it's "neighbour" to the w

## Request and captured context

```json
{
  "context": {
    "current_room": "17759",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17759"
  },
  "created_at": "2026-11-17T14:21:53Z",
  "description": "this is the tower. Not an icon of the tower 1N but this room IS the tower. it's \"neighbour\" to the west, squeezed in room, is actually BELOW. proposal - put this room and room 17758 into one instance. 17758 below, this room above. and place tower icon into this room with entrances from the south here and west in the room 2w atm",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "23c40d3ade147409b10c9c2fea7fcff5",
  "rooms": [
    {
      "authored": {
        "centre": [
          249.25,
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
          2.11277174949646
        ]
      },
      "key": "mume:9136191",
      "map_id": "17759",
      "mmapper_cell": [
        252,
        -62,
        0
      ],
      "name": "An Abandoned Watchtower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:21:58.980Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Moved out of the pack: done 2026-11-17 on main (f7187fe1e, hand_20261117_icons.json): An Abandoned Watchtower 17759 and Old Fortress Ruins 17758 one instance drawn as the roofless watchtower model in the south part of 17758's cell (portal 248.9,-65.2), ways in from 17760 south and 17757 west; Old Watchtower 4655 an instance with the ruined tower shell. The storey lines (17759 over 17758) wait for the next found refresh. Waits for the user's look.

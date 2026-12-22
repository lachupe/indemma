---
id: "MAPEDIT.1049"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0489024746ccc704414dd3fd0927dfa1"
requested_at: "2026-11-19T00:12:47Z"
closed: "2026-11-20"
---

# MAPEDIT.1049 — place a proper cave to the west as an entrance

## Request and captured context

```json
{
  "context": {
    "current_room": "106051",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106051"
  },
  "created_at": "2026-11-19T00:12:47Z",
  "description": "place a proper cave to the west as an entrance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0489024746ccc704414dd3fd0927dfa1",
  "rooms": [
    {
      "authored": {
        "centre": [
          516,
          -77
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
          516,
          -77,
          3.33305025100708
        ]
      },
      "key": "mume:10331412",
      "map_id": "106051",
      "mmapper_cell": [
        516,
        -77,
        0
      ],
      "name": "Underneath the Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:12:52.814Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The tunnel behind Underneath the Forest 106051's hidden door west (space:entrance-to-a-tunnel) is drawn as an instance with a cave mouth: the dark rock entrance model Rock_Entrance_Free_Dark (meshy-entrances, installed) as the space's model, icon cave. Spec hand_20261119_mirkwood_west.json. Undo: drop the entrance-to-a-tunnel line. Visual acceptance: pending.

## Acceptance 2026-11-20: done

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> nice. could be a bit smaller

---
id: "MAPEDIT.1095"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "99c925b058fffb762472e7a0b811e33c"
requested_at: "2026-11-19T01:32:11Z"
closed: "2026-11-20"
---

# MAPEDIT.1095 — the rooms 1s fit well, when just moved in place, 1s of this room and fuerther following the layout

## Request and captured context

```json
{
  "context": {
    "current_room": "111405",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111405"
  },
  "created_at": "2026-11-19T01:32:11Z",
  "description": "the rooms 1s fit well, when just moved in place, 1s of this room and fuerther following the layout",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "99c925b058fffb762472e7a0b811e33c",
  "rooms": [
    {
      "authored": {
        "centre": [
          598,
          -73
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
          598,
          -73,
          3.2472825050354
        ]
      },
      "key": "mume:14719793",
      "map_id": "111405",
      "mmapper_cell": [
        598,
        -73,
        0
      ],
      "name": "Densely Forested Slope"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:32:16.617Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Forest on a Mountain Slope 111406 is moved to just south of Densely Forested Slope 111405 (598,-74; it stood three cells south). Twisted Mountain Forest 111407 east of it is four cells deep (599,-74 to -77, taking the chasm's old cell), so it meets 111406 west and still Black Brook 111408 south; the layout south of it is unchanged. Spec hand_20261119_emyn_nu_fuin.json. Undo: drop the two MAPEDIT.1095 lines. Visual acceptance: pending.

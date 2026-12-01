---
id: "MAPEDIT.1038"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3acf42d41997936d83051acfb40e77b4"
requested_at: "2026-11-19T00:01:55Z"
stage: "shots"
branch: "mapedit/pack-1119"
stage_note: "likely-fixed sweep 2026-11-27 (low): hand spec on main: mapedit_1119_beorn_lands.json; BUT stage_note: acceptance 2026-11-20: broken, see the recor"
---

# MAPEDIT.1038 — instance, togehter with N, S, S D, E, E S, E S S

## Request and captured context

```json
{
  "context": {
    "current_room": "104579",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104579"
  },
  "created_at": "2026-11-19T00:01:55Z",
  "description": "instance, togehter with N, S, S D, E, E S, E S S",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3acf42d41997936d83051acfb40e77b4",
  "rooms": [
    {
      "authored": {
        "centre": [
          498,
          -88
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
          498,
          -88,
          2.17985725402832
        ]
      },
      "key": "mume:11588525",
      "map_id": "104579",
      "mmapper_cell": [
        498,
        -88,
        0
      ],
      "name": "Farmyard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:02:01.021Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/mapedit_1119_beorn_lands.json: the farm (Farmyard 104579, Wooden Barn 104629, Farm House 104627 with its Musty Cellar 104628, Open Space 104580, the Basketmaker's House 104625 and Bedroom 104626) one instance (space:farmyard; the rules' two houses rejected), its way in drawn in the empty cell (498,-79) that its three ways in touch (Compost Pit 104576, Pasture and Fields 104573, Trail near a Village 104581). Undo: drop the lines. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Yes, but needs a better icon, once that takes the room, shows more spacing

Capture rooms: 104579, 1038

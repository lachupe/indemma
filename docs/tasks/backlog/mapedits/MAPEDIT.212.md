---
id: "MAPEDIT.212"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cc918a7a8acc44c7826d72b04e7d2e07"
requested_at: "2026-10-31T13:05:25Z"
closed: "2026-12-12"
---

# MAPEDIT.212 — Edge of the mapped area near River Lhun #104303 / Worn Trail #222 (screenshots in chat, overhead vie

## Request and captured context

```json
{
  "context": {
    "current_room": "104303",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "current",
    "source": "chat (Claude session, typed by user, not in-game mrequest)",
    "viewed_room": "104303"
  },
  "created_at": "2026-10-31T13:05:25Z",
  "description": "Edge of the mapped area near River Lhun #104303 / Worn Trail #222 (screenshots in chat, overhead view).\n1. Strange overlap rendering on the 'free' (unmapped / generated) terrain around the mapped block: hedgerow and terrain layers cut off in hard rectangular seams, patchy dark overlaps.\n2. A greyish-white trail runs north-east out of the mapped area across the free terrain. It is very likely the River Lhun continuing. Why is it grey-white instead of water (user wrote 'not white', probably meaning 'not blue')? Find out what the free-terrain generator draws there.\n3. Connect our mapped river water to that stream so the Lhun keeps flowing beyond the mapped rooms.\n4. The river border at #104303 currently ends abruptly: water stops in a hard-edged blob against the free terrain, and cliffs/rocks on the east bank float or are cut off ('eastern side impossible to enter due to huge rocks at the water'). Make the east bank read as rocky cliffs along a continuing river.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cc918a7a8acc44c7826d72b04e7d2e07",
  "rooms": [
    {
      "authored": {
        "centre": [
          70.0,
          -47.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          70.0,
          -47.0,
          0.0
        ]
      },
      "key": "mume:9673518",
      "map_id": "104303",
      "mmapper_cell": [
        70,
        -47,
        0
      ],
      "name": "River Lhun"
    },
    {
      "authored": {
        "centre": [
          70.0,
          -50.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          70.0,
          -50.0,
          0.0
        ]
      },
      "key": "mume:4839043",
      "map_id": "222",
      "mmapper_cell": [
        70,
        -50,
        0
      ],
      "name": "Worn Trail"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 2026-10-31

Routed to the water track (BAKE.5): the river past the map edge and its colour. The free-terrain overlap seams (item 1) go with it to be looked at.

## Split 2026-11-04

Item 2 (the grey-white trail) is FIX.368 (inland shore sand); item 4 (the water ending in a wall) is FIX.369; item 3 (the river
running on past the rooms) is FEAT.197.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.368/FIX.369/FEAT.197; stays open until that fix lands.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

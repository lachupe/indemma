---
id: "MAPEDIT.688"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bb993f2f631b89e565b94da56c519ae2"
requested_at: "2026-11-13T21:26:35Z"
closed: "2026-11-20"
---

# MAPEDIT.688 — can we please, please, place at least an entrance on the norther edge? small one, but entrance

## Request and captured context

```json
{
  "context": {
    "current_room": "5213",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5213"
  },
  "created_at": "2026-11-13T21:26:35Z",
  "description": "can we please, please, place at least an entrance on the norther edge? small one, but entrance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bb993f2f631b89e565b94da56c519ae2",
  "rooms": [
    {
      "authored": {
        "centre": [
          280.0,
          -76.0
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
          280.0,
          -76.0,
          0.36472487449646
        ]
      },
      "key": "mume:15541596",
      "map_id": "5213",
      "mmapper_cell": [
        280,
        -76,
        0
      ],
      "name": "Thorny Brush"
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

## Outcome 2026-11-14 (batch 4 Old East Road, branch mapedit/batch4-east-road)

Left open, another track's (ways in / openings). The northern edge of Thorny Brush 5213 (280,-76) is the way down to A Dark and Muddy Culvert 99390 ("a long, stone-vaulted passage ... leading under the East Road", 278,-71) and on to the Thorny Cavern 99388; the user wants a small visible entrance there. That is an entrance for a hidden place (a piece in the way-in rules or a hand instance entrance), together with MAPEDIT.689 ("make this and room 1n instance", at 99390) and MAPEDIT.503 (99390 drawn below): take 688, 689 and 503 together with the owner of openings and ways in; read both rooms' words and the door name first (the culvert's stone vault, the brush's "rises sharply to the east"). Nothing changed here. A culvert mouth of stone may need a model: if the owner finds none fits, the row goes in docs/model-requests.md.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already held: the culvert's mouth stands inside Thorny Brush 5213 against its north side, 0.5 x 0.25 (portal map:5213 north of space:thorny-cavern, spec tools/place_by_hand/hand_20261114_thorny_cavern.json, no drift). No edit. Undo: nothing. Visual acceptance: pending.

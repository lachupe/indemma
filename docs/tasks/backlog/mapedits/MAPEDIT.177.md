---
id: "MAPEDIT.177"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4ba20ae54b88d78f99c38e299ca327ca"
requested_at: "2026-10-31T11:50:44Z"
closed: "2026-11-18"
---

# MAPEDIT.177 — this entrance is still looking not so nice. It just stands here in the open, whilst it must be an en

## Request and captured context

```json
{
  "context": {
    "current_room": "86",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "86"
  },
  "created_at": "2026-10-31T11:50:44Z",
  "description": "this entrance is still looking not so nice. It just stands here in the open, whilst it must be an entrance into the mountain. and behind it is also nearly nothing. Please, \"grow\" some mountain behind at least as a join to the mountains to the north. Make the high enough also mountain looking, with points and sharp edges.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4ba20ae54b88d78f99c38e299ca327ca",
  "rooms": [
    {
      "authored": {
        "centre": [
          32.0,
          -45.0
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
          32.0,
          -45.0,
          10.6555709838867
        ]
      },
      "key": "mume:9349375",
      "map_id": "86",
      "mmapper_cell": [
        32,
        -45,
        0
      ],
      "name": "Marble Staircase"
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

Not done in the 2026-10-31 batch: growing a mountain behind the Marble Staircase 86 is a terrain change (the land layer and a bake), its own scope. Open.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): the mountain behind the entrance is grown by LH.40-44 (as 162; peaks 62-78 in radius 2-2.8, with LH.8-11 already there) as a join to the mountains north, and its rock is blue slate (RH.10-12). Shows after the next release bake; height and place are estimates. Undo: drop LH.40-44, RH.10-12. Left: the sharpness of the points (summits are smooth domes, the bake's noise only) and the gate carved into the face (rock/face-family and openings tracks). Visual acceptance: pending.

## Closed 2026-11-17: merged into MAPEDIT.330

The user, 2026-11-17: "combine existing tickets, no need to create new ones. May be merge the descriptions." and, on the proposal to close the outdated ones, "Yes, do both".
The request words are copied verbatim into MAPEDIT.330 (section "Merged in 2026-11-17: MAPEDIT.177 ..."); this record is kept as evidence, status superseded by MAPEDIT.330.

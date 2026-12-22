---
id: "MAPEDIT.631"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "99ea787562717c034fde4a9bd0f747b8"
requested_at: "2026-11-13T19:56:49Z"
closed: "2026-11-14"
---

# MAPEDIT.631 — this whole instance fits perfectly into the world. Only the other exit down (E E N D) should be an i

## Request and captured context

```json
{
  "context": {
    "current_room": "117268",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "117268"
  },
  "created_at": "2026-11-13T19:56:49Z",
  "description": "this whole instance fits perfectly into the world. Only the other exit down (E E N D) should be an instance, the rest fits",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "99ea787562717c034fde4a9bd0f747b8",
  "rooms": [
    {
      "authored": {
        "centre": [
          220.0,
          -54.0
        ],
        "frame": "space:dense-tangled-bushes",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:dense-tangled-bushes",
        "position": [
          220.0,
          -54.0,
          0.0
        ]
      },
      "key": "mume:305393",
      "map_id": "117268",
      "mmapper_cell": [
        220,
        -54,
        0
      ],
      "name": "Dense, Tangled Bushes"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

The ten rooms of tangled bushes from Dense, Tangled Bushes 117268 to Wild Roses 117278 are rooms of the world again, each at its grid cell (all free); only the tunnel under them (Entrance to a Damp Tunnel 117169 to the Dead-end 117166, 4 rooms) stays an instance, named Damp, Narrowing Tunnel, entered by the hidden way down from Tangled Bushes 117275 (east, east, north, down from 117268), its way in inside 117275. Undo: drop the space entry space:dense-tangled-bushes from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road) and apply it again. Visual acceptance: pending.

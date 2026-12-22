---
id: "MAPEDIT.540"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a85b34ce5fdda7085a22d8f7610c2814"
requested_at: "2026-11-09T22:56:54Z"
closed: "2026-11-14"
---

# MAPEDIT.540 — This lower level may be placed rather well next to the upper layer with down exit leading like south

## Request and captured context

```json
{
  "context": {
    "current_room": "13282",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13282"
  },
  "created_at": "2026-11-09T22:56:54Z",
  "description": "This lower level may be placed rather well next to the upper layer with down exit leading like south and down to the layer below",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a85b34ce5fdda7085a22d8f7610c2814",
  "rooms": [
    {
      "authored": {
        "centre": [
          295.0,
          -197.0
        ],
        "frame": "space:ost-in-edhil",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:ost-in-edhil",
        "position": [
          295.0,
          -197.0,
          -1.0
        ]
      },
      "key": "mume:4543070",
      "map_id": "13282",
      "mmapper_cell": [
        295,
        -199,
        0
      ],
      "name": "Riverbluff Walk"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch B2 2026-11-10, spec `tools/place_by_hand/hand_20261110_b2_ost_in_edhil.json`, branch mapedit/ost-in-edhil-b2; plan storage-notes/followup/B2-layout-plan.md with the coordinator's changes): the Speckled Path layer stands one storey down (s-1), MMapper +0,1, beside and south of the hillside row: the four hillside ways down (13249/13253, 13248/13254, 13247/13255, 13246/13256) and 13281/13282 each step down and one cell south, diagonal connectors. The three dead-end estates 13250, 13251, 13252 take the north halves of row -197 (1 x 0.5 cells) and the paths 13253-13255 the south halves, so the estates are not hidden under the hillside row (the half-cell device of MAPEDIT.419). 13256 keeps a full cell. Nothing on s0 covers the layer.
Half cells: a room under a cell is drawn with its contents unstretched; its props take the small room's set (PropArrangement SMALL, two along the long walls) at spots worked out inside its rectangle.
Undo: drop the rooms' lines (and spaces) named here from the spec and apply again, or take the lines tagged hand-20261110-b2-ost-in-edhil out of data/overlays/layout_hand.json.
Visual acceptance: pending (the user's look after the landing).

---
id: "MAPEDIT.541"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "51d9f19b23901e1ea4f7a514f44a1983"
requested_at: "2026-11-09T22:58:16Z"
closed: "2026-11-14"
---

# MAPEDIT.541 — similar with this layer

## Request and captured context

```json
{
  "context": {
    "current_room": "99129",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "99129"
  },
  "created_at": "2026-11-09T22:58:16Z",
  "description": "similar with this layer",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "51d9f19b23901e1ea4f7a514f44a1983",
  "rooms": [
    {
      "authored": {
        "centre": [
          296.0,
          -198.0
        ],
        "frame": "space:ost-in-edhil",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:ost-in-edhil",
        "position": [
          296.0,
          -198.0,
          -2.0
        ]
      },
      "key": "mume:10109843",
      "map_id": "99129",
      "mmapper_cell": [
        296,
        -202,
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

Outcome (batch B2 2026-11-10, spec `tools/place_by_hand/hand_20261110_b2_ost_in_edhil.json`, branch mapedit/ost-in-edhil-b2; plan storage-notes/followup/B2-layout-plan.md with the coordinator's changes): the harbour layer stands one storey under the Riverbluff layer (s-2), MMapper +0,2: 13289/99129 and 13288/13294 step down and one cell south. Ropeworks 13291 and Depot 13295 take the north halves of row -200, 99129, the Causeway 13293 and 13294 the south halves; the piers 99150, 99152 and the Empty Harbour 99151 full cells at row -201. The Harbour's way south to The Estelin 12742 leaves the instance and stays a way out.
Undo: drop the rooms' lines (and spaces) named here from the spec and apply again, or take the lines tagged hand-20261110-b2-ost-in-edhil out of data/overlays/layout_hand.json.
Visual acceptance: pending (the user's look after the landing).

## Update 2026-11-13 (ThinkPad worker, tickets from the user walk)

2026-11-13: Ost-in-Edhil evidence in FIX.485 (portal arch on 12742), MAPEDIT.581 (13289 green strips), MAPEDIT.580 (filler houses); piers FIX.481.

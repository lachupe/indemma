---
id: "MAPEDIT.537"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a92d20cd90cb6feacdf62da506b87ce3"
requested_at: "2026-11-09T22:52:56Z"
closed: "2026-11-14"
---

# MAPEDIT.537 — all this vertical shaft rooms may be placed where they belong. I mean 13322, 13324, 13329, 13352, 13

## Request and captured context

```json
{
  "context": {
    "current_room": "13304",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13304"
  },
  "created_at": "2026-11-09T22:52:56Z",
  "description": "all this vertical shaft rooms may be placed where they belong. I mean 13322, 13324, 13329, 13352, 13351. They may be placed west of 13326, as a shaft. 13326 also needs to be placed U and W of this room 13304",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a92d20cd90cb6feacdf62da506b87ce3",
  "rooms": [
    {
      "authored": {
        "centre": [
          295.0,
          -194.0
        ],
        "frame": "space:ost-in-edhil",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:ost-in-edhil",
        "position": [
          295.0,
          -194.0,
          0.0
        ]
      },
      "key": "mume:16413718",
      "map_id": "13304",
      "mmapper_cell": [
        295,
        -194,
        0
      ],
      "name": "Remains of the City Steps"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch B2 2026-11-10, spec `tools/place_by_hand/hand_20261110_b2_ost_in_edhil.json`, branch mapedit/ost-in-edhil-b2; plan storage-notes/followup/B2-layout-plan.md with the coordinator's changes): the citadel's shaft is one column at 293,-194 in space:ost-in-edhil, west of In the Shadow of the Citadel 13326: Toppled Stacks 13351 (s-1), Raided Lower Gallery 13352 (s0, between the Emporium 13313 and the City Steps 13304; it has no level exits and neither does 13313 east nor 13304 west, so its walls block no way), Venerable Rotunda 13329 (s1, on the plaza), Forsaken Council Chamber 13324 (s2), Sheared Observatory 13322 (s3, the top: FEAT.137 "citadel 4 storeys"). Every way up and down of the shaft stands straight over its room. 13326 stands up and one cell west of 13304 (the diagonal way up, as asked). The rules' house space:toppled-stacks is rejected so the shaft's rooms are the city's (FIX.78's rule; it puts rooms into the town, no world cell is vacated).
The two Airy Descents (13321 north of 13322, 13323 east of it) are deathtraps: never drawn, their death post stands at 13322's side. They stand on s3 over the rooms their falls name (13330, 13326), two storeys down; nothing draws or walks a deathtrap in an instance (MapLayout.deathtrap(), ExitLines, MapElevation skip them), so the two-storey drop needs no change.
Knock-on (FIX.78's spec `tools/place_by_hand/ost_in_edhil_city.json`): with the house rejected the town's stacking lays the Mirdain halls and the water works out anew (the halls at 284..290,-193..-188 on s-1/s-2, Watery End 13378 at 288,-199 s-3). FIX.78's four half-cell lines (Deluged Chute 13379, Fluvial Aqueduct 13381, Drowning Pool 13384, Daunting Grotto 13385) moved with their rooms (+1,+9, a storey down), keeping the same halves over and beside the same rooms; their check meets. Left as the stacking gives them (rules' cells, no hand line): the Fluvial Aqueduct 13386's ways east to 13364 and west to 13370, and the Surging Waterfall 13380 down to 13392, are jumps.
Left as a jump: Toppled Stacks' hidden door north to the Threshold of the House of Mirdain 13350. With the house rejected the stacking puts the Mirdain halls (24 rooms) at 288,-193 s-1, 5 cells west of 13351. Sliding the whole hall group +5,0 east (13350 to 293,-193 s-1, north of 13351) would join the door; that may come later as its own package (it reaches the halls' way down 13357 to 13374 and the west quarter, FIX.78's lines).
Undo: drop the rooms' lines (and spaces) named here from the spec and apply again, or take the lines tagged hand-20261110-b2-ost-in-edhil out of data/overlays/layout_hand.json.
Visual acceptance: pending (the user's look after the landing).

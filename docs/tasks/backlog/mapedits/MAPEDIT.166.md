---
id: "MAPEDIT.166"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.166"
owner: "unassigned"
request_id: "e1dc1a3912e6d0ee4557ba45100788bf"
requested_at: "2026-10-28T22:03:24Z"
closed: "2026-11-20"
---

# MAPEDIT.166 — this instance for sure needs height adjustments

## Request and captured context

```json
{
  "context": {
    "current_room": "119423",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119423"
  },
  "created_at": "2026-10-28T22:03:24Z",
  "description": "this instance for sure needs height adjustments",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e1dc1a3912e6d0ee4557ba45100788bf",
  "rooms": [
    {
      "authored": {
        "centre": [
          392.0,
          -101.0
        ],
        "frame": "space:dark-cavern",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:dark-cavern",
        "position": [
          392.0,
          -101.0,
          -1.0
        ]
      },
      "key": "mume:2732528",
      "map_id": "119423",
      "mmapper_cell": [
        393,
        -101,
        0
      ],
      "name": "Gusty Underground Cavity"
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

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e4-redhorn, branch mapedit/1107-e4-redhorn): Left: no hand line written. Gusty Underground Cavity 119423 is the Dark Cavern instance's room at storey -1 with its only way east to 119424 (same storey); its words ('a depression below', walls with openings west, north and south) give a hollow, but nothing in them or in the capture says which height is wrong; the instance holds 21 rooms at storeys -1..1 under Bottom of the Forest 118188 at 0 in the same cell. A room 'elevation' hand field is allowed (batch E2 used it for the Rat's Nest, fields.elevation in a spec room line), so once the user says what is wrong (floor of the room, the way down from 118617, or the whole cave level) it is one line each. Track: needs the user's concrete height wish. Undo: nothing to undo. Visual acceptance: pending.

The user, 2026-11-08 (answer to the map-edit coordinator): "go as you suggest" — no height wish of the user's; the next batch reads all 21 rooms' words of the Dark Cavern instance (Gusty Underground Cavity 119423, under Bottom of the Forest 118188) and sets their heights by them (hand `elevation` lines), starting from the suspicion that 118188 stands at ~8.3 under a forest at ~10.4; the result goes to the user's look. No open question left.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): read, not edited. The Dark Cavern instance (found space:dark-cavern, 21 rooms, front Ancient Broken Road 117032 east: the Ruined Inn 118617, its loft and cellar and the tunnels under it, Bottom of the Forest 118188 down to Gusty Underground Cavity 119423) is not in the bake's heights.json (instance rooms), so no floor of today can be read from a file, and the effect of hand `elevation` lines inside the instance needs a preview picture. Left 2026-11-19: needs a height probe or preview capture of the instance before lines can be set by the words (the user's "go as you suggest" of 2026-11-08 stands). Visual acceptance: pending.

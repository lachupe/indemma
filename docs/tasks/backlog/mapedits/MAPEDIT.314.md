---
id: "MAPEDIT.314"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "87a40d11deb882411ec77528898faada"
requested_at: "2026-11-01T00:04:48Z"
closed: "2026-11-15"
---

# MAPEDIT.314 — this zone needs an adjustment. this room needs to be squeezed with the room south and room E and roo

## Request and captured context

```json
{
  "context": {
    "current_room": "5380",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5380"
  },
  "created_at": "2026-11-01T00:04:48Z",
  "description": "this zone needs an adjustment. this room needs to be squeezed with the room south and room E and room S also squeezed together. This piece of 2x2 rooms needs then to be located 1s of the rooms 17756 and 17757. rooms 17758 and 17759 should be storey apart, one above the other. As a tower. rooms 17760 and 17763 may be just placed normally to the east. And then 17765 and 17764 should be squeezed in 4735 and 5380 correspondingly. This way this whole area fits into the world",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "87a40d11deb882411ec77528898faada",
  "rooms": [
    {
      "authored": {
        "centre": [
          250.0,
          -67.0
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
          250.0,
          -67.0,
          2.16202449798584
        ]
      },
      "key": "mume:14321951",
      "map_id": "5380",
      "mmapper_cell": [
        250,
        -67,
        0
      ],
      "name": "Hilltop"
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

## Batch 2026-11-01

Group D, spec `tools/place_by_hand/hand_20261101_east_road.json` (layer data/overlays/layout_hand.json), applied, not committed. Done literally: Hilltop 5380 with Grassy Hillside 4710 (south) and 5381 with At a Grassy Dike 4709 squeezed in two cells (247,-66) and (248,-66), directly south of 17756 and 17757 (5380 in the north-east quarter of the first, 4710 its south half, 5381 and 4709 the halves of the second); Abandoned Watchtower 17759 a storey over Old Fortress Ruins 17758 at (249,-65), the tower; 17760 and 17763 left in their cells to the east; A Ruined Wall 17764 squeezed into 5380's cell (north-west quarter) and Cleft 17765 into 4735's (west half, beside 3505). Cost of the plan: the ways 4735-5380, 4710 west and south, 17763-17764 and 17760-17759 are jumps now; the up/down pairs 17764-5380 and 17765-4735 sit side by side in one cell. Undo: drop the spec's lines (`place_by_hand.py apply` with them removed). Visual: storage/mapedit-batch/2026-11-01/D/5380-play.png (squeezed rooms read as one slab; user to judge).

Batch 2026-11-01, second pass (D2): the first layout kept 17760 and 17763 in their old cells, which broke the tower's ways, and left the 2x2 piece's ways to the rest of the Hilltop chain. Now Before an Abandoned Tower 17760 stands south of the tower (249,-66) and On a Ridge 17763 east of it (250,-66), east of the squeezed 2x2 piece. Ways that meet: the piece inside itself (5380 east 5381, south 4710, 4710 east 4709, 5381 south 4709), 3505 east to 17765 (west half of 4735's cell), up/down 17764-5380 and 17765-4735 (same cell), 17757 east 17758, 17760 east 17763. Jumps left, all forced by the plan as worded (the rooms they join lie outside what the plan moves): 4735 east 5380 (3), 4710 west 4711 (4), 4710 south 3501 (6), 17765 east 17764 (3), 17763 south 17764 (3), 17760 west 17761 (5), tower 17759 south 17760 (2: a way across a storey), and the old 4733/4734 down to 17756/17757 (6, there before the batch). Undo: drop the spec's lines.

Batch 2026-11-01, third pass (D3): all-zero not reachable, layer left as D2 (spec unchanged, `check --drift` no drift). Why: the plan puts the 2x2 piece (5380/5381/4710/4709) at cells (247..248,-66), directly south of 17756/17757. Its west ways (4735 e 5380, 4711 e 4710, 17765 e 17764) need 4735, 4711 and 17765 to touch the piece's west edge, which is cell (246,-66) = Hidden Trail 3508 (ways n 3509, s 3507, w 4713); 4711 also needs 3504 west and 3502 south, 3501 must be south of 4710. Putting them there means moving the trail rows 3-4 columns west across the Barren Plains block (4699-4723, about 30 rooms) and the trail east of 3501 (3500, 3499, 3498...), which breaks ways further out. 4710 s 3501 (3501 has 4 ways) cannot be met either, since 3506/3505 stand under the piece. Not done: the user's plan kept. Option not taken: 17764 next to 17765 at (250,-67) with 17763 north of it would mend 17765-17764 and 17763-17764 (4 way entries) but breaks 17764-5380 (2) and the plan "17764 into 5380's cell". Remaining jumps (geo box 243 -74 258 -54), all as D2: 4735 e 5380 (3); 4710 w 4711 (4); 4710 s 3501 (6); 17765 e 17764 (3); 17763 s 17764 (3); 17760 w 17761 (5; 17761 stays beside 17762/4734, east of the tower row is where 17760 must stay for the tower's south way); tower 17759 s 17760 (2, the storey crossing counted by geo; 17760 north back the same); 4733/4734 down to 17756/17757 (6, there before the batch). world_overlay.json holds no position entry for any room of this spec. Play views: storage/mapedit-batch/2026-11-01/D3/5380-play.png (the squeezed rooms read as one grass slab with the tower roof east of it), 4637-play.png (the waterfall nook sits north of the road block; fine).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

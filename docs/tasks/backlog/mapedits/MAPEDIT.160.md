---
id: "MAPEDIT.160"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.160"
owner: "unassigned"
request_id: "1e164afeb40c22b953de78f9459e2fa5"
requested_at: "2026-10-28T21:49:20Z"
closed: "2026-11-02"
---

# MAPEDIT.160 — this whole block is likely a legendhome

## Request and captured context

```json
{
  "context": {
    "current_room": "102659",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102659"
  },
  "created_at": "2026-10-28T21:49:20Z",
  "description": "this whole block is likely a legendhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/aza/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1e164afeb40c22b953de78f9459e2fa5",
  "rooms": [
    {
      "authored": {
        "centre": [
          23.0,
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
          23.0,
          -47.0,
          4.0523099899292
        ]
      },
      "key": "fp:8410e8d87552",
      "map_id": "102659",
      "mmapper_cell": [
        23,
        -47,
        0
      ],
      "name": "Obsidian Corridor"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

## Triage (2026-10-28)

Rooms: Obsidian Corridor, map id 102659, key fp:8410e8d87552, cell (23,-47,0). Not in any hand space today (no layout_hand space lists it).
Legend home check: NOT in tools/special_places.py LEGEND_HOMES (that set names four rooms: Risneth's Chamber, Small but Elegant Home, The Rests of Argonbar, Fantasy's Xanadu) and not among data/special_places.json legend_homes (the list from the possessive-name heuristic, which needs a "Name's" in the room name; this name has none). So a legend home here would be a new hand decision: the user's "likely" is a guess. "Whole block" means its neighbours too (Curving Passageway 102654, and 102653 beside it; see MAPEDIT.161): decide the block from the map's connected rooms and read the descriptions before marking; if player home, use the display LayoutPlacement.LEGEND_HOME as MAPEDIT.109 did for Fornost (31 homes, hidden, a door in the side they are entered by) and add to the legend-home set. Entrance involved: link FEAT.141 (exits umbrella). Group with MAPEDIT.161 and 163 (same area, the Blue Mountains).

Batch: MAPEDIT.160, 161, 163, 164 and 162 are one place (the Blue Mountains gate, cells x 23..32, y -48..-44), one worktree/spec if processed; MAPEDIT.159 is a look and goes with FEAT.144/145.

Outcome / batch / undo / visual acceptance: pending.

Outcome (2026-10-29): judged a legend home, the words support it. The block is the seven rooms 102658 Long Winding Stairwell, 102659/102660 Obsidian Corridor, 102661 Prayer Room, 102662 Stony Hollow, 102663 Stone Chamber, 102664 Vented Smithy: a dead end entered only by the stair down from Durin's Hall 102655, and its words are one dwarf's household (stewards "ready to defend the home", "The inhabitant of this room obviously lives for warfare", a private prayer room, the Bodyguard of Durin's Army's sleeping quarters and own smithy). Now space:obsidian-corridor-home (legend instance, a door at Durin's Hall down, no cells in the world). Not done: 102656 Cramped Retreat and 102657 Poorly-lit Chamber off Durin's Hall read the same (steward "ready to defend the home", behind doors); left alone, the user may say. Undo: drop space:obsidian-corridor-home from the spec and the layer (the rooms stand in the world at their MMapper cells again). Look at: the door at Durin's Hall and that the seven rooms no longer stand loose in the world. Batch: branch mapedit/batch-160-164 (one Blue Mountains batch, 2026-10-29, the user's choice "one batch, my read"; specs tools/place_by_hand/mapedit160_164_blue_mountains.json and mapedit161_halls_passage.json; land_hand.json LH.4). Visual acceptance: pending.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.

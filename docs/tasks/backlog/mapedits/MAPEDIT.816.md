---
id: "MAPEDIT.816"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "533da4a2aa92edb22e50cadce87e23eb"
requested_at: "2026-11-15T00:57:53Z"
closed: "2026-11-17"
---

# MAPEDIT.816 — east is a castle, not a cottage

## Request and captured context

```json
{
  "context": {
    "current_room": "11448",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11448"
  },
  "created_at": "2026-11-15T00:57:53Z",
  "description": "east is a castle, not a cottage",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "533da4a2aa92edb22e50cadce87e23eb",
  "rooms": [
    {
      "authored": {
        "centre": [
          232,
          -174
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          232,
          -174,
          1.15743887424469
        ]
      },
      "key": "mume:2508372",
      "map_id": "11448",
      "mmapper_cell": [
        232,
        -174,
        0
      ],
      "name": "Gate to the Castle Keep"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:58:09.521Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The keep east of the Gate to the Castle Keep is drawn as the castle keep model (Entrance_Castle_Keep.glb), kind keep.
Batch: tools/place_by_hand/hand_20261115_castle_keep.json (spec hand-20261115-castle-keep); undo: drop `model` and `kind` of space:the-entrance-hall-3. Visual acceptance: pending.
Model request: `building:castle-minhiriath-keep` (READY: Entrance_Castle_Keep stand-in, P1) in docs/model-requests.md (2026-11-15)
Outcome (spirecastle, 2026-11-19): the castle instance space:the-entrance-hall-3 (11446, MAPEDIT.894/409/816/459) is drawn as the whole-castle model Minhiriath_Castle_Whole (about 60 m, front gatehouse toward the way in, east from At the Old Well 99279), portal 5 x 5 cells at 233,-174, replacing the retired Entrance_Castle_Keep; in tools/place_by_hand/hand_20261116_castle_gate.json and the hand layer. Undo: drop the `model` of that space. Visual acceptance: pending.
Outcome (user, 2026-11-19): the outside model stays about one room wide; the 5 x 5 meant the inner rooms ("the user, 2026-11-19: the outside model stays about one room wide; the 5 x 5 meant the inner rooms"). It draws one room wide because the bake's building front for 99279:east (mouth_seats.json, house 10 x 8 units) replaces the hand portal size in BuildingFront.shown_of() and placed_of() shrinks the model to it; the hand size [5,5] is not used for the drawn outside. No size change made.

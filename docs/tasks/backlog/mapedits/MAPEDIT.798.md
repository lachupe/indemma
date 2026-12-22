---
id: "MAPEDIT.798"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b09668ba3cd5510878f986a9f73e730b"
requested_at: "2026-11-15T00:03:27Z"
closed: "2026-11-20"
---

# MAPEDIT.798 — rooms 50 97313 97325 97326 97328 97327 may be moved 1 north. Should be! Also rooms directly connecte

## Request and captured context

```json
{
  "context": {
    "current_room": "18058",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "18058"
  },
  "created_at": "2026-11-15T00:03:27Z",
  "description": "rooms 50 97313 97325 97326 97328 97327 may be moved 1 north. Should be! Also rooms directly connected to them may also be adjust to take proper places.  Like 51 18057 18058 and may be some more",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b09668ba3cd5510878f986a9f73e730b",
  "rooms": [
    {
      "authored": {
        "centre": [
          25,
          -45
        ],
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-dwarven-halls-of-the-blue-mountains",
        "position": [
          25,
          -45,
          -1
        ]
      },
      "key": "mume:15132173",
      "map_id": "18058",
      "mmapper_cell": [
        24,
        -42,
        0
      ],
      "name": "Marble Staircase"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:03:42.344Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): Dum Khazdul 50, 97313, 97325, 97326 one row north and 97328, 97327 one row north (the way north from 97328 now meets 97368); Dum Khazdul 51 with Ironworks 52 above it and 53 one north, Broad Tunnel 18057 two rows deep so its way north meets 50 and its way east still meets the Marble Staircase 18058 (18058 keeps its cell: 97309 holds the cell north of it).
Batch: tools/place_by_hand/hand_20261115_dwarven_stair.json (spec hand-20261115-dwarven-stair); undo: drop the ten lines. Visual acceptance: pending.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> almost but not quite, room 18058 must be moved 1n and the rooms may take their normal size

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the Marble Staircase 18058 one cell north (25,-44 of the halls' frame), the Broad Tunnel 18057 one cell again (24,-44) and Dum Khazdul 97309 one cell again (25,-43), so the rooms take their normal size and every way among them meets. Specs tools/place_by_hand/hand_20261115_dwarven_stair.json (18057, 18058) and hand_20261031_blue_mountains.json (97309). Undo: drop the 18058 line, put 18057's at [24,-44.5] size [1,2] and 97309's at [25,-43.5] size [1,2] back, apply both. Visual acceptance: pending.

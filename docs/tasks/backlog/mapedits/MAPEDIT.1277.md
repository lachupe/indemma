---
id: "MAPEDIT.1277"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "28c080260f2cb11a2ff8ab6d4a59987a"
requested_at: "2026-11-28T00:51:44Z"
stage: "shots"
branch: "mapedit/misty-west-1129@219116b24"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# MAPEDIT.1277 — move the rooms 1U and 1uw of this room to the actual S and SE of this room.

## Request and captured context

```json
{
  "context": {
    "current_room": "14645",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14645"
  },
  "created_at": "2026-11-28T00:51:44Z",
  "description": "move the rooms 1U and 1uw of this room to the actual S and SE of this room.",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "28c080260f2cb11a2ff8ab6d4a59987a",
  "rooms": [
    {
      "authored": {
        "centre": [
          351,
          -169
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
          351,
          -169,
          13.75
        ]
      },
      "key": "mume:14595713",
      "map_id": "14645",
      "mmapper_cell": [
        351,
        -169,
        0
      ],
      "name": "Misty Mountains"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T00:51:51.210Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/misty-west-1129, spec tools/place_by_hand/mapedit_1129_misty_west.json (applied; one spec for the batch). No bake: shows after the coordinator's landing bake. Done. Out on a Ledge 14672 (1 up 1 west) to the cell south of 14645 (351,-170), High Mountain Peak 14673 (1 up) south-east (352,-170): the ledge south and the peak south-east so the ledge's way east still meets the peak. The Dwarven Tomb MMapper drew at (351,-170) is in the Old Guarding Cave instance. Undo: drop the 14672 and 14673 lines. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/misty-west-1129@219116b24, spec tools/place_by_hand/mapedit_1129_misty_west.json (+ HS.781-783, sides line mapedit-1278-shadowy-lake-west); space_dump --against shows only the batch rooms and spaces; tests/test_specs_apply.py OK; waits for the coordinator's landing bake.

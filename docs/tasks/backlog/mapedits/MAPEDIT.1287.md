---
id: "MAPEDIT.1287"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e8c91a8ce149cc1845dc595d1fb50832"
requested_at: "2026-11-28T01:05:15Z"
closed: "2026-12-12"
---

# MAPEDIT.1287 — make sure this and 1d are one instance. place this room and this block next to the room 1. Place thi

## Request and captured context

```json
{
  "context": {
    "current_room": "13414",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13414"
  },
  "created_at": "2026-11-28T01:05:15Z",
  "description": "make sure this and 1d are one instance. place this room and this block next to the room 1. Place this line of rooms and the rest W U ofd the room 1d",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "e8c91a8ce149cc1845dc595d1fb50832",
  "rooms": [
    {
      "authored": {
        "centre": [
          332,
          -152
        ],
        "frame": "space:hall-of-celebration",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:hall-of-celebration",
        "position": [
          332,
          -152,
          -1
        ]
      },
      "key": "mume:15422431",
      "map_id": "13414",
      "mmapper_cell": [
        332,
        -152,
        0
      ],
      "name": "Obsidian Room"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-28T01:05:24.272Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Outcome (2026-11-29, laptop map-edit batch)

Branch mapedit/misty-west-1129, spec tools/place_by_hand/hand_20261129_misty_west.json (applied; one spec for the batch). No bake: shows after the coordinator's landing bake. Done. Inside the Hall instance the whole west block (the Obsidian Room line 13414-13409 and the halls, kitchen, throne room, quarters and passages behind it, 17 rooms) moved one east and two south on storey -1, so Obsidian Room 13414 is one cell west and one storey over Dank Passageway 13415 (its way down). Undo: drop the 17 local lines of MAPEDIT.1287. Visual acceptance: pending.

Handoff (2026-11-29): mapedit/misty-west-1129@219116b24, spec tools/place_by_hand/hand_20261129_misty_west.json (+ HS.781-783, sides line mapedit-1278-shadowy-lake-west); space_dump --against shows only the batch rooms and spaces; tests/test_specs_apply.py OK; waits for the coordinator's landing bake.

## Verification 2026-11-30: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Obsidian Room 13414 now joins a long tunnel, but a flat pale-green plate stands loose west of the block, over the void.

Look at: The green plate west of 13414 (orbit).

Pictures:
- <storage>/tmp/shots-s1129q/cmp/me-13414.png

Not staged (2026-11-30 rework): only a code change fixes it. The pale-green plate is the instance surround's way out (src/runtime/world/instance_surround.gd way_out()): a room's worth of the front room's ground past the entrance, here A Crude Stone Shelter 13419 (storey 0, local 334,-154) on its south side toward Before a Stone House 13420 (the front set by MAPEDIT.1286), so the cell 334,-155. way_out() never checks the entrance's storey, so the plate is laid on storey -1 too, where no room stands in that cell, at the entrance's floor height: loose over the void beside the Obsidian Room line (off-screen capture of main, 2026-11-30, orbit over 13414). The before picture shows a plate of the same look further off, so it is likely older than the move of MAPEDIT.1287, which brought this one into view. No hand line removes it without moving the shelter or the front the user asked for. Needs a FIX: way_out() only on the entrance's own storey (and, in a shell frame, only where the shell leaves the mouth open). Left at fixing.
- Needs FIX.724 (way-out plate laid on every storey), filed 2026-11-30 by the laptop rework.

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/misty-west-1129 gone (2026-12-01); back to the open pool.

## Picture check 2026-12-11

Room 13414, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b5/MAPEDIT.1287/13414-play-north.png (one orbit view, laptop).

Verdict: retake. Dark; one instance and placement beside room 1 and the 1d block cannot be judged. Need an overview of the block.

Missing view: Dark; one instance and placement beside room 1 and the 1d block cannot be judged. Need an overview of the block.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Dark; one instance and placement beside room 1 and the 1d block cannot be judged. Need an overview of the block.)

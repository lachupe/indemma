---
id: "MAPEDIT.227"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "690e96d72b83359214ee68482addeea7"
requested_at: "2026-10-31T14:29:24Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.227 — this should be a normal room, not a miniature. Normal room taking place on top of the hill, or its w

## Request and captured context

```json
{
  "context": {
    "current_room": "113726",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113726"
  },
  "created_at": "2026-10-31T14:29:24Z",
  "description": "this should be a normal room, not a miniature. Normal room taking place on top of the hill, or its western \"shelf\" side",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "690e96d72b83359214ee68482addeea7",
  "rooms": [
    {
      "authored": {
        "centre": [
          81.0,
          -70.0
        ],
        "frame": "space:natural-chimney",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          83.0,
          -70.0,
          3.30095100402832
        ]
      },
      "key": "mume:1895895",
      "map_id": "113726",
      "mmapper_cell": [
        80,
        -70,
        -1
      ],
      "name": "Small Shelf"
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

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/tower_hills_chimney.json. Small Shelf 113726 a world room on the hill's western shelf, in the west half of 113001's cell. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> This is a normal room, but fully covered by a misplace entrance of the lower room

## Round 2 2026-11-15 (worker me1115a): no placement change; Small Shelf 113726 is a normal world room (82.75,-70) as asked; it is covered by the chimney's entrance piece (front portal at 82.97,-70, 0.44 wide, straddling the shelf's east edge): the entrance worker's scope. Left in fixing.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): tools/place_by_hand/tower_hills_chimney.json: the Natural Chimney's way in (portal of 113001 west) moved inside Rocky Deadend 113001 against its west side, (83.125,-70), a quarter cell by half, where the drawing on the rock (door_looks inlay) is, off the Small Shelf 113726 (it straddled the shelf's east edge at 82.97). If the entrance piece itself still looks wrong, that is the entrance code (FEAT.224). Undo: drop the portal's at/size and evidence and apply again. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> 113001 room has the entrance west and it is too high. like 10m above the ground

Capture rooms: 113726

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: tower_hills_chimney.json; BUT stage_note: acceptance 2026-11-20: broken, see the record
- the branch field was: mapedit/pack-1119

## Carried over from MAPEDIT.1241 (2026-12-21)

Capture room 113001 looking west. What is left is the height of the entrance.

## Status 2026-12-23

Checked in the baked data of today: it looks met. 113001 floor 1.55; all 13 entrance pieces of 113001:west sit at z 1.28-2.59, entrance kind doorway (side_pieces.bin). 113726 is a world room at 9.96. Guard: verify.py doors.faults() Owed: a picture after the next bake (close on picture MAPEDIT_227:113001:side:west).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

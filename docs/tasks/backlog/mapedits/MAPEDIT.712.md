---
id: "MAPEDIT.712"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1f2682ff2a83d0ff81f008132ca25b7d"
requested_at: "2026-11-14T10:16:27Z"
implementers: ["9202837a-7f98-4ace-89b0-73fb3700c7aa", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits", "mapedit-712"]
landed: "c143702180a0 2026-12-24"
landed_work: "fd3899faa2c9"
asked_user: "2026-12-24 c143702180a0 88789439693987d4 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.712 — exit to the north is just plain, non numenorean archway, without wall.

## Request and captured context

```json
{
  "context": {
    "current_room": "3777",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3777"
  },
  "created_at": "2026-11-14T10:16:27Z",
  "description": "exit to the north is just plain, non numenorean archway, without wall.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1f2682ff2a83d0ff81f008132ca25b7d",
  "rooms": [
    {
      "authored": {
        "centre": [
          230,
          -4
        ],
        "frame": "space:minas-brethil",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:minas-brethil",
        "position": [
          230,
          -4,
          0
        ]
      },
      "key": "fp:acc1830461fd",
      "map_id": "3777",
      "mmapper_cell": [
        230,
        -4,
        0
      ],
      "name": "The Hall of Ancient Tales"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T10:16:37.033Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-14 (%s): the way north out of The Hall of Ancient Tales 3777 into the Cave of History 3776 stood as a loose archway on an edge neither room closed (edge table: doorway_prop loose_arch, both closures none). The hall is stone ("ten times thirty meters in size and made of stone"), so its north side is now the stone wall with the opening, the arch set into it (spec tools/place_by_hand/hand_20261114_mreq_minas_hall.json, boundaries north stone). The arch kit itself (not Numenorean) is the town's kit for this place; a culture change was not made, as the user's words only ask for the wall. Decided by worker, 2026-11-14. Undo: drop the spec's 3777 line. Visual acceptance: pending.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 3777 north: walls now flank it, but the way is still a plain gap between tan panels, no Numenorean arch.

Look at: 3777-side-north

Pictures:
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.712/3777-play-north.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.712/3777-side-north.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.712/3777-overview.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.712/3777-close.png

Capture rooms: 3777

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261114_mreq_minas_hall.json; BUT stage_note: verification 2026-11-15: failed, see the
- the branch field was: mapedit/batch-mreq-1114

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.794 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Read as a description: no wall and no Numenorean arch. Wall met in the 12-23 bake (054ab21b74, 815ee36f86). Arch still cavekit/gate: the cave owns the wall (side.wall_owner), so the way takes the rock doorway. Nothing changed: a hand wall_kit on 3777 would also swap its south way; a general rule moves about 50 ways; a one-way hand line is FIX.794 step 5, not built. Question for the user: give this one way the Numenorean doorway although it is a square 1.1 wide opening instead of the 2.7 wide rock arch (recommended yes)? Views hall-north:3777:eyes:0, cave-south:3776:eyes:180.

## 2026-12-23: the user's decision

The user, 2026-12-23, asked whether 3777's way north gets the hall's Numenorean doorway instead of the rock arch: "For that session about room 3777 - make it numenorean archway".

## 2026-12-23: built

New per-side hand line doorway_kits (bake/edges/kit_face.py stated_kit()); 3777 north = numenorean, square, 1.1 wide, 2.6 high. The south way is untouched. Needs a bake, then the pictures m712hall and m712cave.

## Independent review 2026-12-23 · c143702180a0 · independent Opus review, fresh context

- reviewer: independent Opus review, fresh context
- model: claude-opus-5-6
- day: 2026-12-23
- sha: c143702180a0
- verdict: land
- check: test_edges_kits.py
- remaining: bake, then the pictures m712hall and m712cave: doorway colour against the hall, the block seen from the cave
- source: <storage>/mapedit-batch/1223/sessions/review-712.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

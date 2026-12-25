---
id: "MAPEDIT.802"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c94b622a24b4c53721d09149378e71c4"
requested_at: "2026-11-15T00:08:14Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.802 — should also be a trail here, says joining the paths in the room name

## Request and captured context

```json
{
  "context": {
    "current_room": "593",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "593"
  },
  "created_at": "2026-11-15T00:08:14Z",
  "description": "should also be a trail here, says joining the paths in the room name",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c94b622a24b4c53721d09149378e71c4",
  "rooms": [
    {
      "authored": {
        "centre": [
          32,
          -60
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
          32,
          -60,
          4.4191575050354
        ]
      },
      "key": "mume:629561",
      "map_id": "593",
      "mmapper_cell": [
        32,
        -60,
        0
      ],
      "name": "Joining of Paths"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:08:19.643Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Cause and fix (mapedit/802-trail)

- 593 Joining of Paths (FIELD, no ROAD flags; its words: two paths "team up to make a trail south") sits between 594 Bend in the Path (west)
  and 592 Track Bordering a Forest (east), both trail rooms. FIX.500's trail rooms are read from the NAME (bake/trail_rooms.py
  TRAIL_NAME, decided by Fable 2026-11-14), but the pattern read "path"/"trail" singular only, so a room named for paths or trails meeting
  ("Joining of Paths", "Meeting of the Trails", "Intersecting Paths", "A Crossing of Trails") was no trail room and its ways got the walk's
  faint trace.
- Class: land rooms whose name says paths/trails in the plural: 29 not trail rooms before, 0 after. "Tracks" alone stays footprints (Fable's
  rule); the "beside/near/off..." exclusion now also reads "overlooking" and up to two words between ("Beside the Intersection of
  Trails", "Hill Overlooking a Trail": 5 such rooms were trail rooms before, now not).
- 593's walks to 592 and 594 are full trails (kind 0.5 all along); to 590 and 595 a trail at 593's end fading to the walk.
- tests/test_trail_paint.py: the plural names, the overlooking names, and three rooms Bend in the Path / Joining of Paths / Track Bordering
  a Forest painted one trail through; both fail on the old pattern.
- Bake: the land step (stale.py: code:planes, code:world from bake/trail_rooms.py).

## Validation (2026-11-15, arch)

- quick_gate plain PASSED (143 python modules); tests/test_trail_paint.py fails 2 of 8 on the old pattern, passes on the new.
- Preview bake (land) at 9335bc450 and a capture of 593: before, the trails of 594 and 592 stop short of the room; after, one trail runs
  west to east through 593, with short trails north and south (pictures: storage/m802/before, storage/m802/after).
- world_bake --verify on the preview: ok. The map tier ran 19 of 145 tests before the job's two-hour limit (the machine shared with
  three other previews); its 10 reds (instance_cache, local_spaces, placement_contract, found_equivalence, float, catacomb_entrance,
  bridge_deck_crowd, wall_foot_courses, ground_build, town_sides) are all red in today's m799 and entpos previews as well: not this change.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: mapedit/802-trail@0e48835ba
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Status 2026-12-23

Checked in the baked data of today: it looks met. plural trail names are trail rooms. tests/test_trail_paint.py names "Joining of Paths" Owed: a picture after the next bake (picture).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

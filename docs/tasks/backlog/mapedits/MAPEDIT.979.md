---
id: "MAPEDIT.979"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8303e8ecb5f44ec2f69ed3b39498ed2f"
requested_at: "2026-11-17T22:24:00Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.979 — north is not blocked

## Request and captured context

```json
{
  "context": {
    "current_room": "14517",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14517"
  },
  "created_at": "2026-11-17T22:24:00Z",
  "description": "north is not blocked",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8303e8ecb5f44ec2f69ed3b39498ed2f",
  "rooms": [
    {
      "authored": {
        "centre": [
          334,
          -173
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
          334,
          -173,
          2.72078800201416
        ]
      },
      "key": "mume:8834555",
      "map_id": "14517",
      "mmapper_cell": [
        334,
        -173,
        0
      ],
      "name": "Ridge in the Plains"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T22:24:06.068Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Research 2026-11-18 (green-banks-546 session, read-only; no picture)

Neither FIX.546 nor MAPEDIT.953 covers it. Both sides are composed as `cliff_face` on a floor drop of about 4.5 (14550:west|14551:east
by "drop", 14517:north|14534:south by the words), a face kind whose closing element is the land's own step (side_compose.FACE_KINDS);
the bake lays only rocks, stones and tufts at its foot. Whether the land there shows a face is the question:
- 14551/14550: the room middles stand 0.75 cells apart; the shipped land between them rises 26.4 -> 30.0 at about 0.3 a unit (walkable),
  yet side_checks.way_land_bad() across the side's own line finds a step, so a "no face on walkable land" rule leaves it as it is.
- 14517 north: in the doors census as d_soft_closed (a soft-only span of 4.0 units).
Tried and NOT landed (fix/faceless-faces-977, not pushed): re-composing every face-kind side whose land is walkable straight across it
(side_compose.on_flat(), as closed_sides' opened sides). On the kept land 20261118-093832: 692 more sides re-composed (1146 -> 1838),
T0-T9 failures 0, but d_soft_closed 4526 -> 4573, 14517 north became a thicket course still with a 2.8-unit gap, 14551 east unchanged.
Draft kept at arch storage/tmp/faces977/side_face_draft.py with the census folders.
Next: needs a picture of both sides (what the land shows there) before a class rule; the rocks' density along a face kind's foot is the
other lever (a face kind on a drop under some height, or a cliff the land does not cut, laid as a closing course, not a foot).

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o979): north is a cliff drop with rocks; reads closed. Pictures: ../storage/tmp/walls/before1..3 (arch).

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): no edit: the walls worker's look of 2026-11-22 (o979) found the north a cliff drop with rocks, reading closed on main.
Capture rooms: 14517

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: closed on main per the walls worker look 2026-11-22 (o979); pictures to confirm

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1350 (A side closed by a drop looks open from above: give its rim a standing course), and this ticket waits for it.

## Moved 2026-12-22

This ticket waits for FIX.375 (sides without an exit look open), not for FIX.1350: 14517 north is no drop. Beyond the line the land stands 0.2 to 7.3 over the room's floor and only 6% of it steps down. The side is 81% closed at 1.0, with two gaps of 3.0.

## Status 2026-12-23

Checked in the baked data of today: it looks met. 14517 N: 100% closed at 1.7, no gap (was 81% at 1.0, two gaps of 3.0); rocks Owed: a picture after the next bake (FIX.375 (confirm m979:14517:side:north)).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

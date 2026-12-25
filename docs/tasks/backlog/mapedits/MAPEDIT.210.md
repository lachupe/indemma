---
id: "MAPEDIT.210"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cdb8c90568cb800e2f5590a0bbb2351d"
requested_at: "2026-10-31T13:00:21Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.210 — there is no exit south, also in the room east there is no exit south. Place some bushes or so

## Request and captured context

```json
{
  "context": {
    "current_room": "877",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "877"
  },
  "created_at": "2026-10-31T13:00:21Z",
  "description": "there is no exit south, also in the room east there is no exit south. Place some bushes or so",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cdb8c90568cb800e2f5590a0bbb2351d",
  "rooms": [
    {
      "authored": {
        "centre": [
          62.0,
          -55.0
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
          62.0,
          -55.0,
          0.26048743724823
        ]
      },
      "key": "fp:fa25bb4257ed",
      "map_id": "877",
      "mmapper_cell": [
        62,
        -55,
        0
      ],
      "name": "Outside a Dwarven Home"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_east_lhun.json. Side line: 877 south and 876 south growth (bushes, trees) (sides_hand.json mapedit210-dwarven-home-south); shows after the next bake. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> Still broken

## Outcome 2026-11-15 (me1115c, branch mapedit/me1115c): skipped, belongs to the doors/sides package

"Still broken" (no words) on a closed south side that looks open: 877 south and 876 south carry a hand `growth` line (sides_hand.json mapedit210-dwarven-home-south) but the shipped heights.json lists only a north face for 877 and no capture of the room could be made here. That is the doors and open/closed sides class (m1115j/the sides worker), not a height or layout edit. No change made here; stage stays fixing.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o210): 877 south and 876 south are a line of thicket and trees along the river bank; reads closed from the orbit view. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Triage 2026-11-30

Verdict c (failed verification, still open): Acceptance 2026-11-15 'Still broken'; outcome 2026-11-15 (not fixed, doors/sides class); walls worker look 2026-11-22: 877 S and 876 S read as thicket and trees along the bank, closed from the orbit view, never re-accepted. Unproven. Owner: other: doors/sides (walls). Table: docs/tasks/triage-stale-1130.md.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Needs verification 2026-12-11 (mapedit close pass)

Room 877 and 876, south side: a hand growth line (data/overlays/sides_hand.json, mapedit210-dwarven-home-south) is on main; the walls worker's look of 2026-11-22 read it as thicket and trees along the bank, closed. Take a picture of 877 and 876 looking south.

## Question for the user

Landed and never pictured: is it right when you look at room 877 in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

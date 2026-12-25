---
id: "MAPEDIT.252"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6193d6d1ce44fb7a78425d724a4c72d1"
requested_at: "2026-10-31T23:01:23Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.252 — why is this room so far away from the northern one? Why is it a miniature and not an instance all to

## Request and captured context

```json
{
  "context": {
    "current_room": "113385",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113385"
  },
  "created_at": "2026-10-31T23:01:23Z",
  "description": "why is this room so far away from the northern one? Why is it a miniature and not an instance all together?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6193d6d1ce44fb7a78425d724a4c72d1",
  "rooms": [
    {
      "authored": {
        "centre": [
          68.0,
          -105.0
        ],
        "frame": "space:corridor-by-massive-metal-doors",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:corridor-by-massive-metal-doors",
        "position": [
          68.0,
          -105.0,
          -2.0
        ]
      },
      "key": "mume:3881070",
      "map_id": "113385",
      "mmapper_cell": [
        69,
        -106,
        0
      ],
      "name": "At the Top of Spiral Stairs"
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

## Batch 2026-11-01

Done with MAPEDIT.253: space:corridor-by-massive-metal-doors is now one instance (hand entry, front 110545 down) in tools/place_by_hand/hand_20261101_harlond.json, no hand cells, so At the Top of Spiral Stairs 113385 is laid out with the zone by its exits instead of a miniature. Picture: ~/mume/storage/mapedit-batch/2026-11-01/B/113385-play.png. Not committed. Undo: drop the entry (spec evidence line). Visual acceptance: pending the user (the exit north of 113385 still spans 3 x 5 cells in the zone's frame; check its look).

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> 113385 and 112620 are still fully separated. this two may stand next to each other

## Round 2 2026-11-15 (worker me1115a, branch mapedit/me1115a)

The user: "113385 and 112620 are still fully separated. this two may stand next to each other". Cause: the instance lays its rooms out by exits, and the hidden south door of 112620 (NO_MATCH exit, doorname stonepanel on the far side) is not a way the layout follows, so 113385 stood where its stair down (113384) put it, 3 cells east and 5 south of the hall. Fix (data): a hand place for 113385 in the instance's frame, `at` (65,-101,-2), the cell directly south of 112620 (65,-100,-2), tools/place_by_hand/hand_20261115a.json (layout_hand mume:3881070 local). Its stair down to 113384 (68,-105,-3) is now a stair between non-stacked rooms; the rooms below stay as laid out. Undo: drop that line (spec hand-20261115a).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: mapedit/me1115a@5d6522a92
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Status 2026-12-23

Checked in the baked data of today: it looks met. instance frame: 113385 (64.5,-101.5,-2), 112620 (64.5,-100.5,-2): adjacent cells. tests/test_specs_apply.py (hand line only) Owed: a picture after the next bake (none).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

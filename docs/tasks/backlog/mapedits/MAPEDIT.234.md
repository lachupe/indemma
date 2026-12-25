---
id: "MAPEDIT.234"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "28058888affd8dea40ee9a324165c5a3"
requested_at: "2026-10-31T14:41:31Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 fe3141e74dad006f the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.234 — exit north in this room looks quite passable, whilst it really isnt

## Request and captured context

```json
{
  "context": {
    "current_room": "113176",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113176"
  },
  "created_at": "2026-10-31T14:41:31Z",
  "description": "exit north in this room looks quite passable, whilst it really isnt",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "28058888affd8dea40ee9a324165c5a3",
  "rooms": [
    {
      "authored": {
        "centre": [
          91.0,
          -69.0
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
          91.0,
          -69.0,
          1.9701087474823
        ]
      },
      "key": "fp:97f6f902316b",
      "map_id": "113176",
      "mmapper_cell": [
        91,
        -69,
        0
      ],
      "name": "Sloping Tower Hill"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_tower_hills.json. Side line: 113176 north a cliff (its 'vertical escarpment'); shows after the next bake. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> still looks quite passable. sloppy slope

## Outcome 2026-11-15 (me1115c, branch mapedit/me1115c)

The side line of sides_hand.json only named the closed side's kind, so the north stayed a 4.6 slope. Added a hand cliff fact for 113176 north (readings.json `fp:97f6f902316b`, way down from "below") and HS.674 (113176 at least 6.0 over Damp Forest 112783). Preview bake: 113176 11.63, 112783 5.34 (6.29), a dark rock face now runs along the north edge. Undo: drop the entry and HS.674. Visual: preview capture, user's look pending.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o234): north still a green slope beside a rock face; heights question (HS.674), not a wall. Not in this branch. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Triage 2026-11-30

Verdict c (failed verification, still open): Hand cliff fact and HS.674 landed (1bbb54ad2); acceptance 2026-11-15 'still looks passable, sloppy slope'; walls worker look 2026-11-22: north still a green slope beside a rock face, a heights question. Owner: other: heights/sides (HS.674). Table: docs/tasks/triage-stale-1130.md.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

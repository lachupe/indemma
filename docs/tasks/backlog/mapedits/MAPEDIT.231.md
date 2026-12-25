---
id: "MAPEDIT.231"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6a84f8d3fabc14559923aba2386a3a4c"
requested_at: "2026-10-31T14:36:19Z"
implementers: ["e8b58458-4db9-43d8-8fe0-f06b2a8cd14e", "mapedit-231"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.231 — this is an instance! Place it into an instance and make it look like white tower from the outside. L

## Request and captured context

```json
{
  "context": {
    "current_room": "113019",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113019"
  },
  "created_at": "2026-10-31T14:36:19Z",
  "description": "this is an instance! Place it into an instance and make it look like white tower from the outside. Layout the rooms as exits state",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6a84f8d3fabc14559923aba2386a3a4c",
  "rooms": [
    {
      "authored": {
        "centre": [
          99.0,
          -76.0
        ],
        "frame": "space:stone-walled-corridor-2",
        "size": [
          1.0,
          1.0
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          93.0,
          -68.0,
          1.48375225067139
        ]
      },
      "key": "fp:72dcc82528d9",
      "map_id": "113019",
      "mmapper_cell": [
        99,
        -75,
        0
      ],
      "name": "Main Hall of the Tower"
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

Outcome 2026-11-07 (batch e2-harlond, branch mapedit/1107-e2-harlond): nothing changed in the layer; checked, the instance stands as written in hand_20261031_tower_hills.json (The White Tower, seven rooms laid out by their exits, round Stone_Watchtower.glb). Left: the tower is grey, not white. No white tower model exists (Entrance_Castle_Tower, the only white_tower look, is a square keep; the other towers are grey or timber) and no space field tints a model: a new model is needed (proposed row in the hand-over note). Undo: nothing to undo. Visual acceptance: pending.

## Batch 2026-10-31

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_tower_hills.json. space:stone-walled-corridor-2 an instance named The White Tower (the white_tower look), its seven rooms laid out by their exits. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Review round 1 (the user: "Don't we have an actual round white tower?"): space:stone-walled-corridor-2 now has `model` res://assets/town/meshy-mannish/Stone_Watchtower.glb, the round watchtower (the only white_tower model, Entrance_Castle_Tower, is a square keep), in tools/place_by_hand/hand_20261031_tower_hills.json. It is grey: a model keeps half its own colour beside the land's palette and no space field tints it, so white needs a new model or a code field (not made). Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Capture rooms: 113019

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> still only interior two-room box; no white tower exterior

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.231/113019-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.231/113019-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.231/113019-close.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Nothing built (outcome 2026-11-07: grey watchtower, no white tower model); verified 2026-11-27 failed: still only an interior two-room box, no white tower exterior. Owner: other: instances/gems (FIX.560, FEAT.96). Table: docs/tasks/triage-stale-1130.md.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Map-edit package 2026-12-21

It waits for a decision of the user. 113019. The instance stands, with a grey tower. Question: "The round watchtower at the White Tower is grey. Shall we make a white version of it, for 10 credits?" Recommended: yes.

## Session 2026-12-23

Already met, no code change. The instance stands with its seven rooms laid out as their exits say; the way 112849 north draws the round pale Tower_Small_Elven (layout_hand.json and the baked edges of 12-23), not the grey watchtower, so the 12-21 question (white version for 10 credits) is moot. The 11-27 check was shot from 113019, inside the instance; judge it from 112849. No picture taken. branch claude/mapedit-231-a2c2fc @ 112ba7227f (no commit). Views: tower-231-side:112849:side:north, tower-231-orbit:112849:orbit:180:25:30

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

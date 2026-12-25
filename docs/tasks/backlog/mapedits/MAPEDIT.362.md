---
id: "MAPEDIT.362"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9c96b9d2d4821750b1675ff69f555f16"
requested_at: "2026-11-07T00:37:40Z"
landed: "0b5f16233bb8 2026-12-19"
asked_user: "2026-12-24 0b5f16233bb8 7308fcfb03e9c135 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.362 — and again, to the south ius not a cottage, but a small village or city like settlement

## Request and captured context

```json
{
  "context": {
    "current_room": "120663",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120663"
  },
  "created_at": "2026-11-07T00:37:40Z",
  "description": "and again, to the south ius not a cottage, but a small village or city like settlement",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9c96b9d2d4821750b1675ff69f555f16",
  "rooms": [
    {
      "authored": {
        "centre": [
          210,
          -101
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
          210,
          -101,
          4.15930700302124
        ]
      },
      "key": "mume:9744613",
      "map_id": "120663",
      "mmapper_cell": [
        210,
        -101,
        0
      ],
      "name": "Secluded Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T00:37:46.020Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A trial 2026-11-07, Overgrown Cart Path is one village instance (village icon); a settlement model is wanted (model request). Spec tools/place_by_hand/hand_20261107_greenway.json (batch hand-20261107-greenway, trial review storage-notes/mapedit-1107/a/review.html). Undo: drop the line from the spec and re-apply. Visual acceptance: pending the user's look.

Triage 2026-11-07: batch hand-20261107-greenway (docs/tasks/mapedit-batches-2026-11-07.md).

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> The entrance is still broken. Proposal, add the room to the instance s

## Worker me1115b 2026-11-15 (branch mapedit/me1115b)

Not fixed: the user's proposal (add the room to the instance; the comment is cut off in the acceptance file) changes membership and the way in of the village instance, whose entrance stands in Secluded Hills 120663's south half; entrance worker's ground, and the full words are lost. Picture before: a small village cluster south of 120663 inside a ring of boulders. Left in fixing.

Capture rooms: 120663

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_greenway.json

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the cluster of five cottages south of the player reads as a small village (120663-close, 120663-play-south), but the user's last 'broken' was the entrance, and no picture shows it: side-south is jammed against one dark cottage wall, and beside the cluster a smooth, untextured, stepped grey mass runs south-east of the knoll (120663-close right half, 120663-play-south centre-right). It may be the broken entrance or a rock; the stills cannot tell
Missing view: room 120663 at eye height facing south from the north half of the room, far enough back to show the whole village and its way in, including the grey mass east of the knoll

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

---
id: "MAPEDIT.195"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ab3a3e5a2496492a9ceb10bc0181f9fb"
requested_at: "2026-10-31T12:18:22Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 2d1467ff93b262ef the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.195 — Room 554 may be an instance: its room name says 'in a tree'. Give it a proper model as an instance e

## Request and captured context

```json
{
  "context": {
    "current_room": "543",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "current",
    "source": "chat (Claude session, typed by user, not in-game mrequest)",
    "viewed_room": "554"
  },
  "created_at": "2026-10-31T12:18:22Z",
  "description": "Room 554 may be an instance: its room name says 'in a tree'. Give it a proper model as an instance entry (a tree you climb into), and place it nearer the western border. Related to ticket 9186dd44d61e4722b813eee3b29550c1 (543/554/555 re-layout; 554 slope north).",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ab3a3e5a2496492a9ceb10bc0181f9fb",
  "rooms": [
    {
      "authored": {
        "centre": [
          39.0,
          -53.0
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
          39.0,
          -53.0,
          0.0
        ]
      },
      "key": "mume:6447809",
      "map_id": "554",
      "mmapper_cell": [
        39,
        -53,
        0
      ],
      "name": "Grove of Rowans"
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

Batch 2026-10-31 (branch mapedit/batch-2026-10-31; proofs and pictures: storage/mapedit-batch/2026-10-31/review.html). Spec: tools/place_by_hand/hand_20261031_west_lhun.json. The room 'in a tree' is Inside a Tree 553 (east of 554): space:inside-a-tree-of-rowans, an instance entered at 554's east side. The tree model is FEAT.170. Undo: drop the lines tagged with the spec's name (its evidence says so), or the named side line / HS statement. Visual acceptance: pending, the user's look.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, acc0208b.json):

> This is about room to the east and it is still broken. Nothing is drawn in proper place, it is not a tree drawn and it is drawn as a hut IN THE MIDDLE of the room

Model request: `building:silvan-talan-flet` (requested, P2; FEAT.170) in docs/model-requests.md (2026-11-15)

## Round 2 2026-11-15 (worker me1115a): no placement change. The user's three points (no tree drawn, a hut, standing in the middle) are the instance's way-in model and its position (the entrance worker's scope) plus the tree model (FEAT.170); the room itself is placed as asked (space:inside-a-tree-of-rowans, 553 at 40,-53, way in at 554's east edge). Left in fixing for that worker.

Capture rooms: 543, 554

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (medium): fixed/closed by done ticket FIX.531; hand spec on main: hand_20261031_west_lhun.json

## Model plan (2026-12-11)

- Thing: `building:silvan-talan-flet`
- Classification: ALREADY-WANTED
- Place: map room 554 Grove of Rowans and Inside a Tree 553 (the Lhun Valley)
- Culture: woodland (Silvan / Grey Elves); a rowan grove, a crooked old tree
- Tone: quiet, high, leafy
- Existing models checked: request list row building:silvan-talan-flet (MAPEDIT.195 named in it); the user on 2026-11-15: not a tree drawn, a hut in the middle of the room
- Verdict: Row exists. The user wants a real tree you climb into; see also MAPEDIT.211.
- Importance: P2

Waits on model: building:silvan-talan-flet

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

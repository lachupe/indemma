---
id: "MAPEDIT.562"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c6b25685efe06a0e1ce2161257872cfc"
requested_at: "2026-11-09T23:20:44Z"
closed: "2026-12-12"
---

# MAPEDIT.562 — north should be a nice tower, not this icon. May be a specially rendered after the rooms layout, if 

## Request and captured context

```json
{
  "context": {
    "current_room": "15759",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15759"
  },
  "created_at": "2026-11-09T23:20:44Z",
  "description": "north should be a nice tower, not this icon. May be a specially rendered after the rooms layout, if you will",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c6b25685efe06a0e1ce2161257872cfc",
  "rooms": [
    {
      "authored": {
        "centre": [
          376.0,
          -97.0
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
          376.0,
          -97.0,
          2.12296199798584
        ]
      },
      "key": "mume:1035227",
      "map_id": "15759",
      "mmapper_cell": [
        376,
        -97,
        0
      ],
      "name": "Before the Gates"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance (FIX.522, 2026-11-14, after the user's "THIS IS NOT A TOWER. ITS JUST A GATE"): the hand tower is gone (space:savage-garden's entry dropped from tools/place_by_hand/hand_20261110_broken_road_b5.json and data/overlays/layout_hand.json); Before the Gates 15759 north is the rule's gate front, a gate in a wall: its culture's (mannish) stone arch on the room's north side line (bake/building_fronts.py GATE_PICKS), and where no front is seated the gate icon's own dressed-stone wall with the kit's arch and leaf, never the two white towers, which no gate anywhere draws now (FIX.522's contract, count 0). Needs the package bake. Undo: revert FIX.522's commit (the spec's entry back, re-apply with tools/place_by_hand.py apply). Visual acceptance: pending the user's look.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> Get rid of that fucking 2 white towers model. Just get rid of it. It just never fits, never, nowhere. THIS IS NOT A TOWER. ITS JUST A GATE

Model request: `building:castle-gate-overgrown-plain` (fits with a retexture, needs the user's yes, else new; P1) in docs/model-requests.md (2026-11-15)

## Acceptance 2026-11-15: broken

The user's words (tools/accept.py, 2026-11-15-2257.json):

> The gate is nice, but we need a proper tower icon here. With a few exits, possibly even keeping this current gate at a smaller size

## Addition 2026-11-17 (the user's new request on the same room, merged here instead of a new ticket)

The user, in Before the Gates (15759), request 5e039169fc6da397fb73f61c44e3df64, 2026-11-17 14:49 UTC:

> Not sure if the ticket already exists - the has to be a great model for the complex to the north. Multiple entrances, east, south, west. multi storey tower. Check the descriptions of the rooms

The user, 2026-11-17, on being told this ticket exists: "combine existing tickets, no need to create new ones. May be merge the descriptions."
So this ticket now asks for ONE great model of the whole complex north of the gates: several entrances (east, south and west) and a
multi-storey tower, taken from the rooms' descriptions. It does not undo FIX.522 (2026-11-14: the hand tower at the gate room was
removed after "THIS IS NOT A TOWER. ITS JUST A GATE"): the gate room stays a gate; the tower belongs to the complex beyond it.
For the model session (docs/model-requests.md names 15759).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> North is still the same walled ruin with its big gate, the gate not smaller; the only tower is a corner turret, so it does not read as the tower icon with a few exits the user asked for.

Look at: 15759-side-north, 15759-play-north

Pictures:
- <storage>/tmp/shots-4b17-b2/MAPEDIT.562/15759-play-north.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.562/15759-side-north.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.562/15759-overview.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.562/15759-close.png

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> North is now the ruined castle with a tall round tower (better), but it has only one door, off to the east end of its south face; the way from 15757 on the east runs into a solid wall with two big standing stones in front of it. Not the tower with a few exits the user asked for.

Look at: gem savage-garden in-15757, 15759-side-north

Pictures:
- <storage>/ticket-shots/s1122i-a/MAPEDIT.562/15759-play-north.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.562/15759-side-north.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.562/15759-overview.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.562/15759-close.png

Capture rooms: 15759

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261117_castle.json; BUT stage_note: verification 2026-11-22: failed, see the record
- the branch field was: feat/gems-global@02d8a0112

## Model plan (2026-12-11)

- Thing: `building:castle-ruined-broken-road (placed at 15759 north, 13,885 triangles, space:savage-garden)`
- Classification: READY
- Place: map room 15759 Before the Gates (the Ancient Broken Road), north
- Culture: Dunedain / old Arnor-Cardolan castle (ruined, overgrown)
- Tone: ancient, overgrown, shut, ivy and bushes
- Existing models checked: request list row building:castle-ruined-broken-road (placed 2026-11-17) and FIX.522 (the two white towers deleted, a gate in a wall now); building:castle-gate-overgrown-plain superseded for this room
- Verdict: READY/placed: the "nice tower" of this ticket is the whole-castle model already placed; judge the placed look (FIX.797 verification). No new model.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture. Model wish entered in docs/model-requests.md with this ticket number, room and explanation.

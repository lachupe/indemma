---
id: "MAPEDIT.247"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "184e571237f0e9223ef31134765a60e7"
requested_at: "2026-10-31T22:56:06Z"
landed: "0b5f16233bb8 2026-12-19"
asked_user: "2026-12-24 0b5f16233bb8 1e8a3a78e07ea769 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.247 — this house to the west, i mean the instance entrance, may also take much more space. there is at lea

## Request and captured context

```json
{
  "context": {
    "current_room": "108301",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108301"
  },
  "created_at": "2026-10-31T22:56:06Z",
  "description": "this house to the west, i mean the instance entrance, may also take much more space. there is at least 1 full room to the west for it",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "184e571237f0e9223ef31134765a60e7",
  "rooms": [
    {
      "authored": {
        "centre": [
          63.0,
          -80.0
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
          63.0,
          -80.0,
          0.624575436115265
        ]
      },
      "key": "mume:6785199",
      "map_id": "108301",
      "mmapper_cell": [
        63,
        -80,
        0
      ],
      "name": "A Garden of Herbs and Flowers"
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

Outcome 2026-11-07 (batch e2-harlond, branch mapedit/1107-e2-harlond): the farmhouse is one real building two cells wide, not an icon: the free cell (63,-81) and the full room west of it (62,-81), the cottage model (Cozy_Cottage, 9 high, as MAPEDIT.203's farmhouse); An Overgrown Quarry 108325 (which stood in (62,-81)) is squeezed into the east half of Sandy Field 108297's cell, 108297 keeps the west half, both exits still meet. The garden's west door (108301 west into the kitchen) is now a plain way in on the same house (look none) instead of a second small model beside the garden. Specs: tools/place_by_hand/mapedit39_farmhouse.json (the house) and hand_20261107_e2_harlond.json (the quarry and field). Undo: put the house's portal back at [63,-81] size [1,1] and drop the two room lines (evidence says so). Visual acceptance: pending.

## Batch 2026-11-01

Left out, needs a design call. The house (space:entranceway-inside-a-farmhouse, portal at 63,-81 size 1x1) already holds the one free cell west of An Open Courtyard 1358; the cells west of it (x=62, y -82..-79) all hold world rooms (Overgrown Quarry 108325, A Shack 108324, Apple-Tree 108323, Sand Pit 108299), so no whole free room exists to the west. Which room(s) may the house take over, or may it grow north/south? Nothing written.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Capture rooms: 108301

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: mapedit39_farmhouse.json

## Carried over from MAPEDIT.248 (2026-12-21)

The user, 2026-10-31, from room 1358: "same with the second entrance to the west here - it could also take one full room". Capture room 1358 (west door) too.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows which building is the instance entrance or that it takes a full room west: the spec (tools/place_by_hand/mapedit39_farmhouse.json) puts the farmhouse over two cells (62,-81) and (63,-81) as the Cozy_Cottage model with its front at 1358 west, but the plain hipped-roof box ahead in 108301-play-west is about one cell across and half a cell deep, and the dormered house to its left could equally be the farmhouse; nothing marks either. The carried-over MAPEDIT.248 ask (1358's west door) has no picture at all
Missing view: room 1358 (An Open Courtyard) at eye height facing west at the farmhouse front; room 108301 facing south and south-west at eye height toward the house wall; an overview with the farmhouse's two cells (62,-81),(63,-81) marked so its width can be seen

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

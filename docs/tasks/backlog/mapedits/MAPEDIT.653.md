---
id: "MAPEDIT.653"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "aa65a967e6933e749ac35b7b8265d5e0"
requested_at: "2026-11-13T20:43:48Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.653 — bottom of the SCARP TO THE NORTH

## Request and captured context

```json
{
  "context": {
    "current_room": "3480",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3480"
  },
  "created_at": "2026-11-13T20:43:48Z",
  "description": "bottom of the SCARP TO THE NORTH",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "aa65a967e6933e749ac35b7b8265d5e0",
  "rooms": [
    {
      "authored": {
        "centre": [
          232.0,
          -67.0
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
          232.0,
          -67.0,
          0.83963143825531
        ]
      },
      "key": "mume:4698223",
      "map_id": "3480",
      "mmapper_cell": [
        232,
        -67,
        0
      ],
      "name": "Narrow Trail"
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

## Outcome 2026-11-14 (batch 3 Midgewaters, branch mapedit/batch3-midgewater)

Partly fixed (heights); the rest put back. HS.659: Top of Scarp 4311, north of Narrow Trail 3480, at least 6 over it ("the bottom of a scarp that separates the plains to the north"), today 7.8 over 3.9. Left open: the scarp drawn as a face is FIX.499's (the bake read a side fact up 9.6 on 3480 north and got 2.9). Undo: drop HS.659 from data/overlays/heights_hand.json and bake again. Visual acceptance: pending (no captures taken; heights show after the next bake).

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Status 2026-12-23

Checked in the baked data of today: it looks met. 4311 10.05 over 3480 3.76 (6.3); 20 rock pieces on the side from z 6.0 to 9.6. HS.659. guard: none Owed: a picture after the next bake (none).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

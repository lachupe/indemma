---
id: "MAPEDIT.570"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ae22c1392111e18392a787646832ceae"
requested_at: "2026-11-13T15:42:12Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.570 — the pier is still under water

## Request and captured context

```json
{
  "context": {
    "current_room": "709",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "709"
  },
  "created_at": "2026-11-13T15:42:12Z",
  "description": "the pier is still under water",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ae22c1392111e18392a787646832ceae",
  "rooms": [
    {
      "authored": {
        "centre": [
          41.0,
          -46.0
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
          41.0,
          -46.0,
          4.9558424949646
        ]
      },
      "key": "fp:e060fc241010",
      "map_id": "709",
      "mmapper_cell": [
        41,
        -46,
        0
      ],
      "name": "On a Dock"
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

## Update 2026-11-13 (ThinkPad worker, tickets from the user walk)

Linked: FIX.481 (piers and docks as a class: 709 deck above water, 99150 pillars).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Status 2026-12-23

Checked in the baked data of today: it looks met. water.json docks: 709 floor 21.31 over level 20.81 (0.5 clear). tests/test_water_verdict.py Owed: a picture after the next bake (FIX.481 stays for 99150 pillars).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

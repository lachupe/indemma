---
id: "MAPEDIT.819"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6e538527cbaff269d665bc476047a64d"
requested_at: "2026-11-15T00:59:51Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.819 — when drawin a room below, for some reason its a square with paved road. Should be just water

## Request and captured context

```json
{
  "context": {
    "current_room": "11530",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11530"
  },
  "created_at": "2026-11-15T00:59:51Z",
  "description": "when drawin a room below, for some reason its a square with paved road. Should be just water",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6e538527cbaff269d665bc476047a64d",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -192
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213,
          -192,
          0
        ]
      },
      "key": "mume:1529262",
      "map_id": "11530",
      "mmapper_cell": [
        213,
        -192,
        0
      ],
      "name": "On the Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:59:56.959Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker note (batch mapedit-1115, 2026-11-15): Not done: Under the Bridge 11595 is terrain WATER, drawn as a paved square under On the Bridge 11530 (its way east and west both lead to it); the pave is the surface bake's (a built-name room under open sky), not a layout line. Bake-side ground class; needs a diagnosis with a capture.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 11595 floor WATER, over_water, built false, river ground, storey -1; 11530 bridge deck with flagstones. guard tests/bank_storey_smoke.gd (FIX.908) Owed: a picture after the next bake (MAPEDIT_819:11530:orbit:0:0.6:36 and MAPEDIT_819_2:11595:orbit:0:0.6:36).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

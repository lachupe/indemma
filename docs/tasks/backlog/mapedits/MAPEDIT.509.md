---
id: "MAPEDIT.509"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fc879690841b37dd66bc926328f24c7f"
requested_at: "2026-11-07T17:44:29Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.509 — draw this room above souther one

## Request and captured context

```json
{
  "context": {
    "current_room": "110064",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110064"
  },
  "created_at": "2026-11-07T17:44:29Z",
  "description": "draw this room above souther one",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "fc879690841b37dd66bc926328f24c7f",
  "rooms": [
    {
      "authored": {
        "centre": [
          186.0,
          -130.0
        ],
        "frame": "space:the-catacombs",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-catacombs",
        "position": [
          186.0,
          -130.0,
          -0.5
        ]
      },
      "key": "mume:1086262",
      "map_id": "110064",
      "mmapper_cell": [
        185,
        -130,
        0
      ],
      "name": "The Tunnel"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): The Tunnel (110064) right over The Tunnel 17496 (north half of (184,-132) a storey up). Its way up to the Hatch (110062, left where 336 put it) no longer stands under it: one way that does not meet. Undo: drop the line. Visual acceptance: pending.
Open: the Hatch in the Tunnel (110062, where MAPEDIT.336 put it at (186,-130,0) in the Catacombs, with In the Well north of it) no longer stands over The Tunnel 110064 (now (184,-131.75,0)): 110064's way up does not meet (tools/place_by_hand.py check). Moving the Hatch and the Well a storey up over it would put the Well over its own way up to the Sacrifice Hall (17481, storey 0), so it is left for the user's call.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): already done on main (hand_20261107_barrows.json); its open Hatch/Well question needs the user. Not staged.

Capture rooms: 110064 17496

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (medium): main commit 4fd965d67: FEAT.206: a waterfall down a room's own closed side (from MAPEDIT.517); hand spec on ma

## Status 2026-12-23

Checked in the baked data of today: it looks met. 110064 z0 stands over 17496 (z-1, its north exit leads to 110064) in the same cell; 110062 z+1 above. tests/test_specs_apply.py (hand line only) Owed: a picture after the next bake (hatch/Well question stays in the ticket).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

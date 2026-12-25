---
id: "MAPEDIT.457"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dfb27cba9a38df381342da3417e96691"
requested_at: "2026-11-07T01:06:44Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.457 — exit west looks totally walkable

## Request and captured context

```json
{
  "context": {
    "current_room": "11781",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11781"
  },
  "created_at": "2026-11-07T01:06:44Z",
  "description": "exit west looks totally walkable",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dfb27cba9a38df381342da3417e96691",
  "rooms": [
    {
      "authored": {
        "centre": [
          248.0,
          -175.0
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
          248.0,
          -175.0,
          0.529679000377655
        ]
      },
      "key": "mume:14097074",
      "map_id": "11781",
      "mmapper_cell": [
        248,
        -175,
        0
      ],
      "name": "Small Hill"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): closed side line mapedit457-small-hill-west (cliff) in data/overlays/sides_hand.json: Small Hill's west, the drop to the Greyflood its words name. Drawn after the next bake. Undo: drop the line. Visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Needs verification 2026-12-11 (mapedit close pass)

Room 11781 Small Hill, west side: a hand cliff line (data/overlays/sides_hand.json, mapedit457-small-hill-west) is on main since 2026-11-07, no verifier picture yet. Take a picture of 11781 looking west.

## Question for the user

Landed and never pictured: is it right when you look at room 11781 in the game? (The user, 2026-12-16: "put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it".)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

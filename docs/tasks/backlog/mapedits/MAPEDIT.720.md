---
id: "MAPEDIT.720"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "51fb0b011c83b5dec2cb66d76e3db7b5"
requested_at: "2026-11-14T15:32:52Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 6a8fd57caa5d33a4 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.720 — this bump in the terrain, like S E of me, should very likely be removed. I dont mind it, but i bet i

## Request and captured context

```json
{
  "context": {
    "current_room": "3488",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3488"
  },
  "created_at": "2026-11-14T15:32:52Z",
  "description": "this bump in the terrain, like S E of me, should very likely be removed. I dont mind it, but i bet its a mistake",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "51fb0b011c83b5dec2cb66d76e3db7b5",
  "rooms": [
    {
      "authored": {
        "centre": [
          226,
          -65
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
          226,
          -65,
          -0.0398055352270603
        ]
      },
      "key": "mume:15459524",
      "map_id": "3488",
      "mmapper_cell": [
        226,
        -65,
        0
      ],
      "name": "Trail along the Marsh"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T15:32:58.396Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Diagnosis 2026-11-14 (batch mreq-1114, branch mapedit/batch-mreq-1114)

Needs code (height stage), not hand data. Trail along the Marsh 3488 (226,-65) stands at floor -0.18 with its marsh neighbours (3487, 4293-4295 at -0.2 to -0.3), but its east and south neighbours carry cliff faces between rooms of the same floor: 3487 faces `eC3 sC3`, 4293 `nC3 wC2`, 3486 `wC3`. They come from the cliff_foot / "steep_slope north" readings of 3488 (landform cliff_foot, elevation raised; sd-2 steep_slope north, drawn as S) that raise the marsh foot as a ridge. The bump south east of the user is that band of cliff faces on flat floors. Suggested fix: the height stage should not stamp a cliff band between two rooms whose floors differ by under a step (drop C faces where the floors are level), or a rule that cliff_foot on a marsh trail gives no raise. Same stage as MAPEDIT.721/722. Left open.

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Looked again on main 6ff034652 (picture ../storage/ground-bumps/main1/t720-3488.png on arch, heights.json): the 11-14 cause is gone. 3488 -1.0, 3487 -1.0, 4293-4295 -1.1, 4294 (south-east) a flat cell (max 0.3); the cliff faces between equal floors (3487 eC3 sC3, 4293 nC3 wC2) are no longer there (3487 is now nR1eB3sB3, bank dressing). The rises left near 3488 are the scarp itself (4318 8.0, 3485 2.3 with land to 11.4) and Mouth of Gully 3486 (0.3, land to 4.8). No change made; stays fixing until its own picture shows the user's bump gone (the verifier's check).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: fcee58187 (2026-11-14) names it; branch mapedit/batch-mreq-1114 gone; nothing reopened it (ticket cleanup 2026-12-01)
- the branch field was: mapedit/batch-mreq-1114

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

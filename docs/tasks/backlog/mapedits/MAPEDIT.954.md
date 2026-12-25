---
id: "MAPEDIT.954"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0d9bdc7f3dff22ae80b55f550356ea24"
requested_at: "2026-11-17T21:25:06Z"
verification: {"visual": "At 11540 the paving meets the defensive walls without a void. Both alleys remain passable. The north gate has a flush threshold."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Check the wall feet from 11541 and 11544 and measure both flanks of the gate between 11543 and 11215."
deep_check: "Approach from 11540, inspect both side alleys and cross the northern gate in both directions. Check the closed leaf separately."
landed: "89cca6448a11 2026-12-22"
landed_work: "e545d9f8942c"
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit", "House kit", "a5f8f5c6-04fe-56ed-bc1d-20d6af8ef71f"]
review: {"reviewer": "independent review for the acceptance page, 2026-12-24", "model": "claude-sonnet-5-6", "day": "2026-12-24", "sha": "95d38da78bdd", "verdict": "land", "check": ["structure_dial_smoke"], "remaining": "no picture; FIX.1574 open at 11540", "source": "<storage>/verify-queue/review-accept-1224.md", "landed": "89cca6448a11 2026-12-22", "topic": {}, "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
asked_user: "2026-12-24 89cca6448a11 aa69adbd7789b71d the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.954 — the city walls here also have a gap between the room and the wall. THis is nopt bad per se, but it l

## Request and captured context

```json
{
  "context": {
    "current_room": "11540",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11540"
  },
  "created_at": "2026-11-17T21:25:06Z",
  "description": "the city walls here also have a gap between the room and the wall. THis is nopt bad per se, but it leaves a gap",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0d9bdc7f3dff22ae80b55f550356ea24",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -188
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
          -188,
          0
        ]
      },
      "key": "mume:4217921",
      "map_id": "11540",
      "mmapper_cell": [
        213,
        -188,
        0
      ],
      "name": "Before the North Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T21:25:11.440Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

## Acceptance

- At 11540 the paving meets the defensive walls without a void. Both alleys remain passable. The north gate has a flush threshold. See [House Kit acceptance](../../../plan/house-kit-track.md#topic-acceptance).

## Integration and verification, 2026-12-21

Covered by FEAT.633 for the split city wall footing in 31244c7133. Verify from the reported room and the adjoining walls. The local follow-up 9ea4415e26 covers nonstandard plots separately.

## Outcome pending visual review, 2026-12-21

Local 1386ab7a9a extends the inner stone face to the actual edge below the wall walk. Check the two alleys at 11540 and keep gates flush. The outer line stays fixed.

## Independent review 2026-12-24 · 95d38da78bdd · independent review for the acceptance page, 2026-12-24

- reviewer: independent review for the acceptance page, 2026-12-24
- model: claude-sonnet-5-6
- day: 2026-12-24
- sha: 95d38da78bdd
- verdict: land
- check: structure_dial_smoke
- remaining: no picture; FIX.1574 open at 11540
- source: <storage>/verify-queue/review-accept-1224.md
- recorded_by: 98eadd96-ad25-5797-8023-ee0843e66119

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

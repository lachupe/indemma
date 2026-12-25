---
id: "MAPEDIT.669"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cc5ac1e5d753c3822148441eb1441fce"
requested_at: "2026-11-13T21:02:38Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.669 — entrances, openings etc job is done, but there is no archway. Missing states ther eshould be one, bu

## Request and captured context

```json
{
  "context": {
    "current_room": "3425",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3425"
  },
  "created_at": "2026-11-13T21:02:38Z",
  "description": "entrances, openings etc job is done, but there is no archway. Missing states ther eshould be one, but",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cc5ac1e5d753c3822148441eb1441fce",
  "rooms": [
    {
      "authored": {
        "centre": [
          238.0,
          -78.0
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
          238.0,
          -78.0,
          1.13153874874115
        ]
      },
      "key": "mume:9702057",
      "map_id": "3425",
      "mmapper_cell": [
        238,
        -78,
        0
      ],
      "name": "Old East Road"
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

## Outcome 2026-11-14 (batch 5 ruined castles, branch mapedit/batch5-ruins)

Open, needs code plus a model. The reading of 3425 says an archway south through the hedge (door_reads.json holds `archway` with no look or material), but no stage draws an archway in a hedge on an open road side, and the room card lists it under Missing. Triage: an edge rule for an `archway` or `gap_in_hedge` exit of an outdoor side (DoorLook / edge_ways) and a timber arch piece; the piece is the row `module:timber-archway-burnt` in docs/model-requests.md. No hand line can say it (the hand layers have no per-side opening for a world side). Visual acceptance: pending.

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Left open: needs code plus a model, unchanged since 2026-11-14. Old East Road 3425 has ways N, S, E, W; the archway through the south hedge is the row `module:timber-archway-burnt` in docs/model-requests.md (status requested, no model yet) and an edge rule that draws an archway on an outdoor side.

Waits on model: module:timber-archway-burnt

## Model plan (2026-12-11)

- Thing: `module:timber-archway-burnt`
- Classification: ALREADY-WANTED
- Place: map room 3425 Old East Road, the archway through the south hedge
- Culture: Dunedain / Numenorean craft (burnt oak beams, excellent joinery)
- Tone: burnt, battered, ancient, still strong
- Existing models checked: request list row module:timber-archway-burnt (requested, P3, MAPEDIT.669 named in it)
- Verdict: Row exists. Also needs a hedge-gap archway edge rule (code).
- Importance: P3

## Status 2026-12-23

Checked in the baked data of today: it looks met. edge 3425:south|4590:north arch kind timber from the reading; thickets leave a 3.8 unit gap at the middle. guard: none Owed: a picture after the next bake (picture MAPEDIT_669:3425:side:south; burnt look is a model: module:timber-archway-burnt (P3)).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

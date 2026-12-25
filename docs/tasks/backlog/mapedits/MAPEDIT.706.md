---
id: "MAPEDIT.706"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b2ce2e48cee84bb5a37e24b0a16639bf"
requested_at: "2026-11-13T21:48:38Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.706 — some sort of ruined fort with an entrance, numenorean, would be nice to have

## Request and captured context

```json
{
  "context": {
    "current_room": "5567",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5567"
  },
  "created_at": "2026-11-13T21:48:38Z",
  "description": "some sort of ruined fort with an entrance, numenorean, would be nice to have",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b2ce2e48cee84bb5a37e24b0a16639bf",
  "rooms": [
    {
      "authored": {
        "centre": [
          320.0,
          -73.0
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
          320.0,
          -73.0,
          0.87890625
        ]
      },
      "key": "mume:776438",
      "map_id": "5567",
      "mmapper_cell": [
        320,
        -73,
        0
      ],
      "name": "Before the Gate"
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

Open: the fort has its hand site (instances_hand: ruined Dunedain walled fort, gate on 5567 east); the outside look, a ruined Numenorean fort with its entrance, waits on `building:numenorean-fort-ruined` (raised to P2, this ticket added to its row). Visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Model plan (2026-12-11)

- Thing: `building:numenorean-fort-ruined (installed)`
- Classification: READY
- Place: map room 5567 Before the Gate (the Old East Road, the Last Bridge fort, ruined to the north)
- Culture: Dunedain / Numenorean (the Last Bridge fort)
- Tone: ancient, ruined, river-eroded, grey
- Existing models checked: request list row building:numenorean-fort-ruined (installed, MAPEDIT.706 named in it)
- Verdict: READY/FIT: place the installed ruined fort at the hand site; same model as 672 and 683.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Status 2026-12-23

Checked in the baked data of today: it looks met. edge 5567:east portal Numenorean_Fort_Ruined.glb 8x8, space:the-last-bridge-fortress. tests/test_specs_apply.py (hand line only) Owed: a picture after the next bake (picture mapedit706:5567:orbit:90:0.45:30 (entrance is EAST)).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

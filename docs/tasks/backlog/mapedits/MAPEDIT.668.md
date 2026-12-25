---
id: "MAPEDIT.668"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "60bafd7efdbe1fc098cca3e0f44d714f"
requested_at: "2026-11-13T21:00:48Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.668 — we need a model of dunadan mansion for this and other similar places

## Request and captured context

```json
{
  "context": {
    "current_room": "4765",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4765"
  },
  "created_at": "2026-11-13T21:00:48Z",
  "description": "we need a model of dunadan mansion for this and other similar places",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "60bafd7efdbe1fc098cca3e0f44d714f",
  "rooms": [
    {
      "authored": {
        "centre": [
          233.0,
          -72.0
        ],
        "frame": "space:left-wing-of-a-dunadan-mansion",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:left-wing-of-a-dunadan-mansion",
        "position": [
          233.0,
          -72.0,
          0.0
        ]
      },
      "key": "mume:3920576",
      "map_id": "4765",
      "mmapper_cell": [
        233,
        -72,
        0
      ],
      "name": "Left Wing of a Dunadan Mansion"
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

Open: needs a model. Added a row `building:dunedain-mansion-worn` to docs/model-requests.md (the Dunadan mansion for 4765 and similar manors); nothing in assets/, data/things or keep/meshy fits (only the generic house and the Numenorean tower/gatehouse briefs). The space (Left Wing, 3 rooms) already draws as a worn Dunedain house by its reading, so no hand data helps until the model exists. Visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Model plan (2026-12-11)

- Thing: `building:dunedain-mansion-worn (installed 2026-11-15, 5,089 triangles, piece mapedit_models_dunedain_mansion_worn)`
- Classification: READY
- Place: map room 4765 Left Wing of a Dunadan Mansion (the Old East Road instance of 3 rooms) and the Refurnished and Scorched Mansion rooms
- Culture: Dunedain / Numenorean (an old manor, squatters now)
- Tone: worn but standing, dusty, muted
- Existing models checked: request list row building:dunedain-mansion-worn (modelled and INSTALLED, not placed)
- Verdict: READY: the mansion exists; the ticket becomes: place it as the outside of the instance.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Status 2026-12-23

Checked in the baked data of today: it looks met. edge 4765:south|4771:north portal model Dunedain_Mansion_Worn.glb. tests/test_specs_apply.py (hand line only) Owed: a picture after the next bake (picture).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

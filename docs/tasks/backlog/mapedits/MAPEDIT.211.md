---
id: "MAPEDIT.211"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bd0dd7e79246f0d29f4a85b5e214387a"
requested_at: "2026-10-31T13:01:26Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.211 — ticket for a better model for this up the tree room type

## Request and captured context

```json
{
  "context": {
    "current_room": "1119",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1119"
  },
  "created_at": "2026-10-31T13:01:26Z",
  "description": "ticket for a better model for this up the tree room type",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bd0dd7e79246f0d29f4a85b5e214387a",
  "rooms": [
    {
      "authored": {
        "centre": [
          61.0,
          -51.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 1
      },
      "display": {
        "frame": "",
        "position": [
          61.0,
          -51.0,
          1.15326082706451
        ]
      },
      "key": "fp:7793b2b4b2f9",
      "map_id": "1119",
      "mmapper_cell": [
        60,
        -51,
        0
      ],
      "name": "Up in a Tree"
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

## Batch 2026-10-31

The model is FEAT.170.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.170.

Model request: `building:silvan-talan-flet` (requested, P2; FEAT.170) in docs/model-requests.md (2026-11-15)

Epic: FEAT.272 (exits down and up), 2026-11-17

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open. Waits on model: building:silvan-talan-flet (docs/model-requests.md).

## Model plan (2026-12-11)

- Thing: `building:silvan-talan-flet`
- Classification: ALREADY-WANTED
- Place: map room 1119 Up in a Tree (the Lhun Valley)
- Culture: woodland (Silvan / Grey Elves of the Lhun valley; a natural tree you climb into)
- Tone: quiet, high, leafy, safe
- Existing models checked: request list row building:silvan-talan-flet (requested P2, MAPEDIT.195 and 211 named in it); installed building:mallorn-talan (a 6.5 m Mallorn deck) and houses_treehouse exist; not checked in keep/
- Verdict: Row exists. Note: this room is a natural climbable tree, not a Lorien flet; check whether the installed mallorn talan or the treehouse fits before ordering.
- Importance: P2

## Status 2026-12-23

Checked in the baked data of today: it looks met. 1119 is aloft with tree_platform in rooms.json (FIX.1120). guard: none Owed: a picture after the next bake (picture decides the look; FEAT.170 open).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

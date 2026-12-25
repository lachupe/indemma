---
id: "MAPEDIT.519"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2cbd748b418b9474f52e84f7fe3ddef3"
requested_at: "2026-11-07T17:51:02Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 243b123deaeca33e the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.519 — why is this village round? Is it actually?

## Request and captured context

```json
{
  "context": {
    "current_room": "120597",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120597"
  },
  "created_at": "2026-11-07T17:51:02Z",
  "description": "why is this village round? Is it actually?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2cbd748b418b9474f52e84f7fe3ddef3",
  "rooms": [
    {
      "authored": {
        "centre": [
          214.0,
          -106.0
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
          214.0,
          -106.0,
          3.15557074546814
        ]
      },
      "key": "mume:2620519",
      "map_id": "120597",
      "mmapper_cell": [
        214,
        -106,
        0
      ],
      "name": "Field in Front of the Ruins"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch A follow-up 2026-11-07, answered, no hand line: the village model drawn south of Field in Front of the Ruins is a ring (a closed palisade round the buildings) because the ruined-village model is; the room's words say only a wall of smooth trunks on both sides of the path, widening round shadowy buildings farther in the abandoned town, nothing round. Needs a model decision (a rectangular or open palisade), see the hand-over. Spec tools/place_by_hand/hand_20261107_greenway.json. Visual acceptance: pending the user's look.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> Well, it is NOT round. replace the model. Do not draw it over like 5 rooms also

Model request: `building:ruined-village-street-mannish` (new, P1) in docs/model-requests.md (2026-11-15)

## Triage 2026-11-30

Verdict c (failed verification, still open): No commit; acceptance 2026-11-14 broken: the village is not round, replace the model and do not draw it over five rooms; model request building:ruined-village-street-mannish still open. Owner: cities (ruined village model). Table: docs/tasks/triage-stale-1130.md.

## Model plan (2026-12-11)

- Thing: `building:ruined-village-street-mannish (installed 2026-11-15, 11,140 triangles, piece mapedit_models_ruined_village_street_mannish)`
- Classification: READY
- Place: map room 120597 Field in Front of the Ruins and the abandoned town south of it (Greenway, the Road to Tharbad); also 354
- Culture: Men of the North / Eriador (Greenway ruined town)
- Tone: abandoned, crumbling, shadowy, muted
- Existing models checked: request list row building:ruined-village-street-mannish (INSTALLED); building:ruined-village-mannish (ring, the one drawn now)
- Verdict: READY: replace the round ruined-village model by the street model (open at both ends, not drawn over five rooms); a placement job.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.

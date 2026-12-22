---
id: "MAPEDIT.1198"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6679b830f3d6e82d13de4ea2eba4db80"
requested_at: "2026-11-25T22:45:55Z"
closed: "2026-12-12"
---

# MAPEDIT.1198 — i bet we had something better in mind for the cottage south. right now there is just one house hangi

## Request and captured context

```json
{
  "context": {
    "current_room": "6161",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6161"
  },
  "created_at": "2026-11-25T22:45:55Z",
  "description": "i bet we had something better in mind for the cottage south. right now there is just one house hanging in the middle of 2x2 room. We generated amodel for it didnät we?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "6679b830f3d6e82d13de4ea2eba4db80",
  "rooms": [
    {
      "authored": {
        "centre": [
          345,
          -82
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
          345,
          -82,
          1.00501024723053
        ]
      },
      "key": "mume:11227556",
      "map_id": "6161",
      "mmapper_cell": [
        345,
        -82,
        0
      ],
      "name": "A Concealed Enclosure"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:46:00.637Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-30 laptop batch, mapedit/batch3-1130, the Trollshaws and the Ettenmoors rim): asks for a model: the caravan station's cottage south of A Concealed Enclosure 6161 (A Dusty Hallway 6165, hidden door); which made model fits needs the model process (check existing Meshy models first), not a hand line. Left open.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Model plan (2026-12-11)

- Thing: `none (the house-model pick rule: FIX.797 step 3, bake/model_choice.py); candidate installed cottages exist`
- Classification: NOT-A-MODEL
- Place: map room 6161 A Concealed Enclosure and the cottage south (A Dusty Hallway 6165, hidden door), the Old East Road
- Culture: Men of Eriador / Dunedain caravan station (timber)
- Tone: weathered, hidden, ivy, disused
- Existing models checked: assets.py find caravan: nothing; installed cottages: houses_tudor_cottage, houses_cosy_hut, building:village-house-timber-mannish; FIX.797: "one house hanging in the middle" is the default cottage fall-through
- Verdict: NOT-A-MODEL: which made model fits is the chooser rule (FIX.797), not a missing model; verify in a capture after FIX.797 lands. For the coordinator: if the chooser reports a fallback here, then it becomes a request.
- Not a model request: no row; the ticket stays as it is.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture. Model wish entered in docs/model-requests.md with this ticket number, room and explanation.

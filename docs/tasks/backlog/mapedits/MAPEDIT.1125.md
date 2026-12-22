---
id: "MAPEDIT.1125"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e8927ad5bce2795701c8ae93c93d9fb2"
requested_at: "2026-11-20T00:34:09Z"
closed: "2026-12-12"
---

# MAPEDIT.1125 — do we even have a hobbit wall, entrances and culture?! We need one!

## Request and captured context

```json
{
  "context": {
    "current_room": "103074",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "103074"
  },
  "created_at": "2026-11-20T00:34:09Z",
  "description": "do we even have a hobbit wall, entrances and culture?! We need one!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e8927ad5bce2795701c8ae93c93d9fb2",
  "rooms": [
    {
      "authored": {
        "centre": [
          171,
          -73
        ],
        "frame": "space:inside-a-dim-hobbit-hole",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-a-dim-hobbit-hole",
        "position": [
          171,
          -73,
          0
        ]
      },
      "key": "fp:894e14082c68",
      "map_id": "103074",
      "mmapper_cell": [
        171,
        -73,
        0
      ],
      "name": "Inside a Dim Hobbit Hole"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:34:18.968Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Waits on model: module:hobbit-wall-kit (docs/model-requests.md; this ticket added to its row 2026-12-01, worker me-1201d).

## Model plan (2026-12-11)

- Thing: `module:hobbit-wall-kit`
- Classification: ALREADY-WANTED
- Place: map room 103074 Inside a Dim Hobbit Hole
- Culture: hobbit (Shire and Old Forest hobbit holes)
- Tone: homely, mossy, warm, round doors
- Existing models checked: request list row module:hobbit-wall-kit (requested, MAPEDIT.1125 named in it); installed hobbit things houses_hobbit_hole, hobbit_long_burrow, hobbit_two_wing, hobbit_overgrown and others exist, and 13 hobbit entries in place_culture.json; building:hobbit-mossy-burrow requested
- Verdict: Answer to the ticket: hobbit houses (outsides) exist, a hobbit wall and entrance kit does not; that is the row. Row exists.
- Importance: P3

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

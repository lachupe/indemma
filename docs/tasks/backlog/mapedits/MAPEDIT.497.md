---
id: "MAPEDIT.497"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "41ddce6a8b7ad7d900138edd50a54358"
requested_at: "2026-11-07T17:33:30Z"
closed: "2026-12-12"
---

# MAPEDIT.497 — and give the rooms some roof look?

## Request and captured context

```json
{
  "context": {
    "current_room": "11582",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11582"
  },
  "created_at": "2026-11-07T17:33:30Z",
  "description": "and give the rooms some roof look?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "41ddce6a8b7ad7d900138edd50a54358",
  "rooms": [
    {
      "authored": {
        "centre": [
          216.0,
          -188.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 2
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          216.0,
          -188.0,
          2.0
        ]
      },
      "key": "fp:a54ba3fbf3be",
      "map_id": "11582",
      "mmapper_cell": [
        216,
        -184,
        0
      ],
      "name": "Atop the Roof"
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

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: the rooftop rooms (11579-11584) draw as cobbled paving; a roof surface (shingle or slate floor) is not among the floor kinds (tools/readings_materials.py FLOORS), so it needs a floor kind and its look first.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

## Model plan (2026-12-11)

- Thing: `none (a floor kind)`
- Classification: NOT-A-MODEL
- Place: map room 11582 Atop the Roof (Tharbad rooftops 11579-11584)
- Culture: Dunedain / Tharbad (city of Men)
- Tone: weathered, old, slate and shingle
- Existing models checked: tools/readings_materials.py FLOORS has no roof surface kind; assets.py find roof; the pavement drawn now is cobble
- Verdict: NOT-A-MODEL: a floor kind with a shingle or slate roof look is a texture and rule job (FEAT.174 floor textures), no 3D piece. For the coordinator: stays open as a floor-kind ticket.
- Not a model request: no row; the ticket stays as it is.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture. Model wish entered in docs/model-requests.md with this ticket number, room and explanation.

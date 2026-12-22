---
id: "MAPEDIT.973"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "10b8c6e2730de40f64216e12718f2b43"
requested_at: "2026-11-17T22:20:36Z"
closed: "2026-12-12"
---

# MAPEDIT.973 — the apparently default HUGE stone gate is used there instead of the palisade gate

## Request and captured context

```json
{
  "context": {
    "current_room": "13935",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13935"
  },
  "created_at": "2026-11-17T22:20:36Z",
  "description": "the apparently default HUGE stone gate is used there instead of the palisade gate",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "10b8c6e2730de40f64216e12718f2b43",
  "rooms": [
    {
      "authored": {
        "centre": [
          318,
          -210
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
          318,
          -210,
          3.99796199798584
        ]
      },
      "key": "mume:4573720",
      "map_id": "13935",
      "mmapper_cell": [
        318,
        -210,
        0
      ],
      "name": "In Front of a Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T22:20:41.237Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker 2026-12-01 (branch mapedit/land-rest-1201): changed: spec tools/place_by_hand/hand_20261201_land_rest.json: space:in-a-small-encampment (the camp entered south from 13935) drawn with the palisade gate model (res://assets/props/meshy-next/Dunland_Palisade_Gate.glb, the villages' ring gate) instead of the bake's stone gate. Undo: drop the space line. Shows after the next bake (the bake seats the hand's model).

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: mapedit/land-rest-1201
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture. Model wish entered in docs/model-requests.md with this ticket number, room and explanation.

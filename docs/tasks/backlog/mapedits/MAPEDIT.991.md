---
id: "MAPEDIT.991"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9db85218bbb5ff1227d756cc52c6d80d"
requested_at: "2026-11-18T21:44:53Z"
closed: "2026-12-12"
---

# MAPEDIT.991 — the exit south needs to be quite a bit gentler, needs a ledge or something

## Request and captured context

```json
{
  "context": {
    "current_room": "15267",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15267"
  },
  "created_at": "2026-11-18T21:44:53Z",
  "description": "the exit south needs to be quite a bit gentler, needs a ledge or something",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9db85218bbb5ff1227d756cc52c6d80d",
  "rooms": [
    {
      "authored": {
        "centre": [
          382,
          -150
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
          382,
          -150,
          23.1657600402832
        ]
      },
      "key": "mume:5660169",
      "map_id": "15267",
      "mmapper_cell": [
        382,
        -150,
        0
      ],
      "name": "The Redhorn Pass"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T21:44:58.888Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): the way stated gentler: data/overlays/land_hand.json walk LW.2, the way between The Redhorn Pass 15267 and 15268 (about 4.4 higher on the last bake) walked at grade 0.3, a long gentle path instead of a step (bake/hand.py walk_grades(), as LW.1 of MAPEDIT.1303). Needs a bake.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: mapedit/land-300-1201
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

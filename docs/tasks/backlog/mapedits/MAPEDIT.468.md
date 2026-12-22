---
id: "MAPEDIT.468"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "be25ac25e47c2b7a3d4de6141c925ae6"
requested_at: "2026-11-07T01:56:18Z"
closed: "2026-12-12"
---

# MAPEDIT.468 — this room need to be where its parent rooms are

## Request and captured context

```json
{
  "context": {
    "current_room": "12365",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12365"
  },
  "created_at": "2026-11-07T01:56:18Z",
  "description": "this room need to be where its parent rooms are",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "be25ac25e47c2b7a3d4de6141c925ae6",
  "rooms": [
    {
      "authored": {
        "centre": [
          278.0,
          -172.0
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
          278.0,
          -172.0,
          0.154434785246849
        ]
      },
      "key": "mume:10963649",
      "map_id": "12365",
      "mmapper_cell": [
        278,
        -172,
        0
      ],
      "name": "Glanduin River"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): no change: Glanduin River (12365) stands at its MMapper cell, beside all three rooms its exits lead to (12379 north, 12366 south, 12364 west); likely the causeway's heights (466-469) made it look apart. Left for the user's look after the bake. Visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): no change needed: the room stands beside all three rooms its exits lead to (earlier outcome 11-07); not simple (nothing to spec). Not staged.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Done already (outcome 2026-11-07, checked again on today's edges.json): Glanduin River 12365 stands at its MMapper cell, its exits north 12379, south 12366 and west 12364 all open and level. Nothing to move; staged shots for the picture.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: done on main, see the worker note 2026-12-01

## Picture check 2026-12-11

Room 12365, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b1/MAPEDIT.468/12365-play-north.png (one orbit view, laptop).

Verdict: retake. River room is in the water, but its parent rooms are not identifiable here. Need a wider top view with neighbouring rooms marked.

Missing view: River room is in the water, but its parent rooms are not identifiable here. Need a wider top view with neighbouring rooms marked.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (River room is in the water, but its parent rooms are not identifiable here. Need a wider top view with neighbouring rooms marked.)

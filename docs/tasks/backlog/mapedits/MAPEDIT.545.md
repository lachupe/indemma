---
id: "MAPEDIT.545"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b166ea7727a1a086bb7cc13712e8edb4"
requested_at: "2026-11-09T23:00:59Z"
closed: "2026-12-12"
---

# MAPEDIT.545 — this room is broken, needs to be a proper pier or dock, not a square watery room

## Request and captured context

```json
{
  "context": {
    "current_room": "13144",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13144"
  },
  "created_at": "2026-11-09T23:00:59Z",
  "description": "this room is broken, needs to be a proper pier or dock, not a square watery room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b166ea7727a1a086bb7cc13712e8edb4",
  "rooms": [
    {
      "authored": {
        "centre": [
          329.0,
          -169.0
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
          329.0,
          -169.0,
          1.0521399974823
        ]
      },
      "key": "mume:5846298",
      "map_id": "13144",
      "mmapper_cell": [
        329,
        -169,
        0
      ],
      "name": "A Disused Dock"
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

## Fable review note, 2026-11-11

Re-owned to P2.2 as FIX.444 (stated floor planks is read by no stage). Source: storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md finding 8.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): main already does it: A Disused Dock 13144 is baked as a planked dock over the water (data/world/water.json `docks`: deck floor 5.03 over the reach's level 4.53, water room 13145; room_floors.json `planks`; surface.json plate kind `deck`), no longer a square watery room. Staged shots for the verifier's look on the whole room.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: already on main, evidence in the record (map-edit worker 2026-12-01)

## Picture check 2026-12-11

Room 13144, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b3/MAPEDIT.545/13144-play-north.png (one orbit view, laptop).

Verdict: retake. Top-down only; deck and fence seen, but not confirmed against the complaint. Need a close side view of the bank.

Missing view: Top-down only; deck and fence seen, but not confirmed against the complaint. Need a close side view of the bank.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Top-down only; deck and fence seen, but not confirmed against the complaint. Need a close side view of the bank.)

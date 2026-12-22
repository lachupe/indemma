---
id: "MAPEDIT.470"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "52f72747b3568342624a99bc8db9a39d"
requested_at: "2026-11-07T01:57:19Z"
closed: "2026-12-12"
---

# MAPEDIT.470 — no exit north

## Request and captured context

```json
{
  "context": {
    "current_room": "12379",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12379"
  },
  "created_at": "2026-11-07T01:57:19Z",
  "description": "no exit north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "52f72747b3568342624a99bc8db9a39d",
  "rooms": [
    {
      "authored": {
        "centre": [
          278.0,
          -171.0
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
          -171.0,
          0.154434785246849
        ]
      },
      "key": "mume:1286948",
      "map_id": "12379",
      "mmapper_cell": [
        278,
        -171,
        0
      ],
      "name": "Forglanduin River"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): closed side line mapedit470-forglanduin-north (ruin): the fallen columns and stone of the causeway north of the pool (12379 has no way north). After the next bake. Undo: drop the line. Visual acceptance: pending.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o470): north is the causeway's broken columns over the pool, water on both sides: by the user's answer of 2026-11-22 (connections across water stay open) left as it is unless asked again. Pictures: ../storage/tmp/walls/before1..3 (arch).

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): already on main: closed side line mapedit470-forglanduin-north (sides_hand.json); the walls look of 2026-11-22 left the causeway north open by the user's answer on water (connections across water stay open); no new edit.
Capture rooms: 12379

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: already on main per sides_hand mapedit470-forglanduin-north; pictures to confirm

## Picture check 2026-12-11

Room 12379, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b2/MAPEDIT.470/12379-play-north.png (one orbit view, laptop).

Verdict: retake. A bridge spans the river just north of the room; from above it cannot be told whether the room has an open way north. Need a view from the river looking north under the bridge.

Missing view: A bridge spans the river just north of the room; from above it cannot be told whether the room has an open way north. Need a view from the river looking north under the bridge.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (A bridge spans the river just north of the room; from above it cannot be told whether the room has an open way north. Need a view from the river looking north under the bridge.)

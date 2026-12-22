---
id: "MAPEDIT.611"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2d8c2289615db59dc851778b8a97949b"
requested_at: "2026-11-13T19:18:13Z"
closed: "2026-12-16"
---

# MAPEDIT.611 — or actually dont squeeze it into southern room. There is enough space. Question is though, why the w

## Request and captured context

```json
{
  "context": {
    "current_room": "3915",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3915"
  },
  "created_at": "2026-11-13T19:18:13Z",
  "description": "or actually dont squeeze it into southern room. There is enough space. Question is though, why the western wall is not drawn. And we need a pool...",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2d8c2289615db59dc851778b8a97949b",
  "rooms": [
    {
      "authored": {
        "centre": [
          218.0,
          -7.0
        ],
        "frame": "space:fornost-erain",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          218.0,
          -7.0,
          0.0
        ]
      },
      "key": "mume:10342579",
      "map_id": "3915",
      "mmapper_cell": [
        218,
        -7,
        0
      ],
      "name": "In the Pool"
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

## Triage 2026-11-14 (arch)

Put back (code and model). The western side of In the Pool 3915 (218,-7) has no exit (the Ruined King's Road 877618 is west) yet is not drawn closed: the class FIX.496. "we need a pool": a warm shallow pool inside the bath room needs a pool look (a basin with water in an indoor room); added as a row to docs/model-requests.md (prop:thermal-pool-basin). The room keeps its full cell (MAPEDIT.610 withdrawn by this request).

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o611): In the Pool 3915's west wall stands now. The pool basin is a model row (prop:thermal-pool-basin). Pictures: ../storage/tmp/walls/before1..3 (arch).

## Walls worker round 3, 2026-11-22

The user, 2026-11-22: "I guess bring the wall back closer, likely everywhere". Fornost's ring back on the common line (no GAP), on fix/miniature-walls; see MAPEDIT.602. 3915's own west wall stood already (picture o611). Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The western wall of 3915 is drawn now, but In the Pool 3915 still has no pool: the whole room is plain cobbles.

Look at: 3915-close

Pictures:
- <storage>/tmp/shots-ef78-b2/MAPEDIT.611/3915-play-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.611/3915-play-west.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.611/3915-side-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.611/3915-side-west.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.611/3915-overview.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.611/3915-close.png

Capture rooms: 3915

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): fixed/closed by done ticket MAPEDIT.610; BUT stage_note: verification 2026-11-22: failed, see the record
- the branch field was: fix/miniature-walls

## Decision 2026-12-11 (mapedit-decide-1211)

Closed without a question (2026-12-11): the west wall of 3915 stands (walls worker 2026-11-22), the room keeps its full cell (MAPEDIT.610), and the pool is the model request prop:thermal-pool-basin in docs/model-requests.md, which is where it is tracked.

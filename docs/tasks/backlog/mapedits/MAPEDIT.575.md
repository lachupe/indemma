---
id: "MAPEDIT.575"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6737afb42d156f051843fc7c79921779"
requested_at: "2026-11-13T16:10:58Z"
closed: "2026-12-12"
---

# MAPEDIT.575 — this is a fucking cave, not an indoors building.

## Request and captured context

```json
{
  "context": {
    "current_room": "17827",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17827"
  },
  "created_at": "2026-11-13T16:10:58Z",
  "description": "this is a fucking cave, not an indoors building.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6737afb42d156f051843fc7c79921779",
  "rooms": [
    {
      "authored": {
        "centre": [
          322.0,
          -182.0
        ],
        "frame": "space:a-small-cave-2",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-small-cave-2",
        "position": [
          322.0,
          -182.0,
          0.0
        ]
      },
      "key": "mume:14751207",
      "map_id": "17827",
      "mmapper_cell": [
        322,
        -182,
        0
      ],
      "name": "A Small Cave"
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

## Update 2026-11-13 (ThinkPad worker, tickets from the user walk)

Fix class ticket: FIX.482 (217 cave-named INDOORS rooms). In work: branch fix/cave-not-house (ThinkPad worker).

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: caves named INDOORS drawn as a building is FIX.482 (branch fix/cave-not-house).

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Picture check 2026-12-11

Room 17827, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b3/MAPEDIT.575/17827-play-north.png (one orbit view, laptop).

Verdict: retake. Dark rock mound with a hollow, odd flat plane above it. Looks cave-like outside but interior not seen. Need an inside view.

Missing view: Dark rock mound with a hollow, odd flat plane above it. Looks cave-like outside but interior not seen. Need an inside view.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Dark rock mound with a hollow, odd flat plane above it. Looks cave-like outside but interior not seen. Need an inside view.)

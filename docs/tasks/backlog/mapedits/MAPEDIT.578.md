---
id: "MAPEDIT.578"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "15540cff88f997aca721f0a3f827d99f"
requested_at: "2026-11-13T16:17:56Z"
closed: "2026-12-12"
---

# MAPEDIT.578 — this is a mountain cliff - where is the cliff? East is some mouintain plateau, but its flat land. 2 

## Request and captured context

```json
{
  "context": {
    "current_room": "13525",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13525"
  },
  "created_at": "2026-11-13T16:17:56Z",
  "description": "this is a mountain cliff - where is the cliff? East is some mouintain plateau, but its flat land. 2 east the same. N E there is an entrance into the cave, which is just up there standing alone in the nearly middle of the room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "15540cff88f997aca721f0a3f827d99f",
  "rooms": [
    {
      "authored": {
        "centre": [
          325.0,
          -192.0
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
          325.0,
          -192.0,
          3.60224175453186
        ]
      },
      "key": "mume:12736525",
      "map_id": "13525",
      "mmapper_cell": [
        325,
        -192,
        0
      ],
      "name": "Mountain Cliff"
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

## Outcome 2026-11-13 (batch 1113)

Outcome 2026-11-13 (batch 1113, branch mapedit/batch-1113): Two `set_in` height statements (data/overlays/heights_hand.json): HS.642 sets Mountain Cliff 13525 into the land on its east side by at least 4.6 (a cliff face where Mountain Plateau 13668 lies, 0.46 over the ledge today), and HS.643 sets the plateau 13668 into the land east by at least 3.0 (High Mountain Ridge 13524 is 1.0 over it today; "2 east the same"). Check after the next bake: heights.json statements HS.642/643 and side_facts of 13668 (west), 13524. Undo: drop the two statements and bake again. Visual acceptance: pending (no preview bake or captures made; the lead batches the bake).

## Open questions

- "N E there is an entrance into the cave, which is just up there standing alone in the nearly middle of the room": not touched. North then east of 13525 is Grassy Foothills 13667 (floor 14.1, side `sR3`) with a door south to 13911, an entrance model standing on open foothills. That is the entrance-placement class (an opening needs rock to be set into); question: is a hand hill/rock face for the 13911 mouth wanted, or the entrance epic's rule?
- The step sizes (4.6 and 3.0) are my reading of "cliff" (a storey) and "plateau steps up"; the user may want more or less after the look.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1951.json):

> The cliff should be like twice higher, including plateu to the east

## Outcome 2026-11-15 (me1115c, branch mapedit/me1115c)

Cause of "still flat": HS.642/643 were `set_in` statements, which bake/side_facts.py skips on a side a way crosses (13525 east and 13668 east are walked), so only 0.75 of height was drawn. Replaced by `above` orders at twice the first reading: Mountain Plateau 13668 at least 9.2 over the ledge 13525 (HS.642), High Mountain Ridge 13524 at least 6.0 over the plateau (HS.643). Preview bake: 13525 12.6, 13668 21.8, 13524 27.8; the wide capture shows the mountain stepping up. The cave entrance standing alone (N E, 13911) is the entrance worker's. Undo: drop both statements.

## Triage 2026-11-30

Verdict c (failed verification, still open): HS.642/643 redone at twice the height (outcome 2026-11-15, preview only); never re-accepted, and the cave entrance standing alone on foothills (13911) is an open question. Unproven. Owner: other: heights; entrance placement open question. Table: docs/tasks/triage-stale-1130.md.

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

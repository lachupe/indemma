---
id: "MAPEDIT.466"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a67b0c131c03df2e290113e5475f4d73"
requested_at: "2026-11-07T01:54:59Z"
closed: "2026-12-12"
---

# MAPEDIT.466 — this room is BELOW the bridge

## Request and captured context

```json
{
  "context": {
    "current_room": "95762",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "95762"
  },
  "created_at": "2026-11-07T01:54:59Z",
  "description": "this room is BELOW the bridge",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a67b0c131c03df2e290113e5475f4d73",
  "rooms": [
    {
      "authored": {
        "centre": [
          277.0,
          -170.0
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
          277.0,
          -170.0,
          0.350182563066483
        ]
      },
      "key": "mume:10428754",
      "map_id": "95762",
      "mmapper_cell": [
        275,
        -170,
        -1
      ],
      "name": "Under the Causeway"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): height statements HS.161/162: The Great Causeway (12139) and the Ruined Bridge (12138) at least 5 units over the rooms under them in their cells (95762, 95761), so the room is below the deck and the deck fades over the body. After the next bake. Undo: drop the statements. Visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Picture check 2026-12-11

Room 95762, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b1/MAPEDIT.466/95762-play-north.png (one orbit view, laptop).

Verdict: retake. Marker sits under the bridge edge from above, but the bridge deck hides it. Need a view from below/side showing the room under the span.

Missing view: Marker sits under the bridge edge from above, but the bridge deck hides it. Need a view from below/side showing the room under the span.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Marker sits under the bridge edge from above, but the bridge deck hides it. Need a view from below/side showing the room under the span.)

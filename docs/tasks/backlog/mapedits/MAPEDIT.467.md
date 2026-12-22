---
id: "MAPEDIT.467"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "92de5d97929727cb4ff20d253b92a280"
requested_at: "2026-11-07T01:55:06Z"
closed: "2026-12-12"
---

# MAPEDIT.467 — this room is BELOW the bridge

## Request and captured context

```json
{
  "context": {
    "current_room": "95760",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "95760"
  },
  "created_at": "2026-11-07T01:55:06Z",
  "description": "this room is BELOW the bridge",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "92de5d97929727cb4ff20d253b92a280",
  "rooms": [
    {
      "authored": {
        "centre": [
          279.0,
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
          279.0,
          -170.0,
          0.36281418800354
        ]
      },
      "key": "mume:2181386",
      "map_id": "95760",
      "mmapper_cell": [
        277,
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): height statement HS.163: On the Great Causeway (12133) at least 5 units over Under the Causeway (95760). After the next bake. Undo: drop HS.163. Visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Picture check 2026-12-11

Room 95760, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b1/MAPEDIT.467/95760-play-north.png (one orbit view, laptop).

Verdict: retake. Player marker not visible; bridge is opaque from above. Need a low side or under-bridge view to show the room is below the deck.

Missing view: Player marker not visible; bridge is opaque from above. Need a low side or under-bridge view to show the room is below the deck.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: retake (Player marker not visible; bridge is opaque from above. Need a low side or under-bridge view to show the room is below the deck.)

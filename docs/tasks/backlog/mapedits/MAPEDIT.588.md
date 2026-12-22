---
id: "MAPEDIT.588"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "11520a3fd2b96352ac487c170d4959f7"
requested_at: "2026-11-12T22:16:12Z"
closed: "2026-12-12"
---

# MAPEDIT.588 — This room is "inside a tree" Not a dwarven building. Outside it's also presented as a hut, But it ha

## Request and captured context

```json
{
  "context": {
    "current_room": "553",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "553"
  },
  "created_at": "2026-11-12T22:16:12Z",
  "description": "This room is \"inside a tree\" Not a dwarven building. Outside it's also presented as a hut, But it has to be a tree, likely old one or something. Check the room descriptions and fix this.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "11520a3fd2b96352ac487c170d4959f7",
  "rooms": [
    {
      "authored": {
        "centre": [
          40.0,
          -53.0
        ],
        "frame": "space:inside-a-tree-of-rowans",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-a-tree-of-rowans",
        "position": [
          40.0,
          -53.0,
          0.0
        ]
      },
      "key": "mume:14431904",
      "map_id": "553",
      "mmapper_cell": [
        40,
        -53,
        0
      ],
      "name": "Inside a Tree"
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

## Triage 2026-11-14 (arch worker, intake of 11 desktop requests)

Group B (MAPEDIT.588): 553 Inside a Tree drawn as a dwarven building, outside as a hut. This is TW10 of the entrance epic's
fallbacks (RC4, FEAT.224: a fallback places a stock piece instead of the words' tree; the instance reading's type loses to a
culture/kind default). Owner: the entrance track (FEAT.224 RC4, also FEAT.274 words-first resolver). Not a mapedit batch.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1370 (Barns and the insides of trees are drawn with the town's stone kit).

---
id: "MAPEDIT.482"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4ffc334542457a9b90cfafb6fb661bd0"
requested_at: "2026-11-07T17:18:47Z"
closed: "2026-12-12"
---

# MAPEDIT.482 — why is there a sort of paved road seen below the bridge? This rendered piece is not necessary in our

## Request and captured context

```json
{
  "context": {
    "current_room": "11530",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11530"
  },
  "created_at": "2026-11-07T17:18:47Z",
  "description": "why is there a sort of paved road seen below the bridge? This rendered piece is not necessary in our case, when there is a river visible below",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4ffc334542457a9b90cfafb6fb661bd0",
  "rooms": [
    {
      "authored": {
        "centre": [
          213.0,
          -192.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213.0,
          -192.0,
          0.0
        ]
      },
      "key": "mume:1529262",
      "map_id": "11530",
      "mmapper_cell": [
        213,
        -192,
        0
      ],
      "name": "On the Bridge"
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

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

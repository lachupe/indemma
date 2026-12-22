---
id: "MAPEDIT.476"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3506dbf4fbe62fb5180983fce316427a"
requested_at: "2026-11-07T17:15:07Z"
closed: "2026-12-12"
---

# MAPEDIT.476 — north room, the instance, does not need walls. I would actually remove the cottage house and replace

## Request and captured context

```json
{
  "context": {
    "current_room": "11509",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11509"
  },
  "created_at": "2026-11-07T17:15:07Z",
  "description": "north room, the instance, does not need walls. I would actually remove the cottage house and replace it by a special model, which makes sure - everyone understandss this is a chiefs house. Also, the house would required no walls W N and E of it, as right now.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3506dbf4fbe62fb5180983fce316427a",
  "rooms": [
    {
      "authored": {
        "centre": [
          211.0,
          -196.0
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
          211.0,
          -196.0,
          0.0
        ]
      },
      "key": "mume:3153083",
      "map_id": "11509",
      "mmapper_cell": [
        211,
        -197,
        0
      ],
      "name": "Master Road"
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

Triage 2026-11-14 (arch): a model: row `building:tharbad-chiefs-mansion` in docs/model-requests.md (the Inner Yard 11567-11572 drawn from outside as one mansion through the white archway, its own walls the yard's bounds, no walls west, north and east). The walls go with the model (FEAT.178 models track). Stays open.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: the city icon may cover it; verify pictures

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture. Model wish entered in docs/model-requests.md with this ticket number, room and explanation.

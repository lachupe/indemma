---
id: "MAPEDIT.663"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7c58efd8a76fa4945bc78f72842bd64c"
requested_at: "2026-11-13T20:52:28Z"
closed: "2026-12-12"
---

# MAPEDIT.663 — place the brige visually diagonally, north to east.

## Request and captured context

```json
{
  "context": {
    "current_room": "3474",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3474"
  },
  "created_at": "2026-11-13T20:52:28Z",
  "description": "place the brige visually diagonally, north to east.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7c58efd8a76fa4945bc78f72842bd64c",
  "rooms": [
    {
      "authored": {
        "centre": [
          237.0,
          -67.0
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
          237.0,
          -67.0,
          1.66780436038971
        ]
      },
      "key": "mume:12627409",
      "map_id": "3474",
      "mmapper_cell": [
        237,
        -67,
        0
      ],
      "name": "A Rickety Rope Bridge"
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

Put back (code). A bridge drawn diagonally, from the path north of it to the east (3475 to 3473): a bridge's line follows its two ways in a straight line today; a turned or diagonal bridge is FEAT.124 (bridges: turns, narrower, longer, arched). The squeeze that makes the tie easier is done (MAPEDIT.665: 3475 and the bridge room 3474 share the cell 237,-67).

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Left open, filed as FEAT.447. A Rickety Rope Bridge 3474 has ways north and east only; FEAT.124 (2026-10-27) draws such a corner bridge as an L, two arms, not one diagonal deck, and no hand layer can say diagonal. Question for the user: should every bridge whose two ways meet at a corner be drawn as one diagonal deck, or only this one by a hand line?

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

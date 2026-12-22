---
id: "MAPEDIT.334"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "628e9f9e5416deb7ef570b535f1b50ff"
requested_at: "2026-11-06T23:59:39Z"
closed: "2026-12-12"
---

# MAPEDIT.334 — is there already a ticket about this place? At least this room and i bet room west also is actuallz 

## Request and captured context

```json
{
  "context": {
    "current_room": "555",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "555"
  },
  "created_at": "2026-11-06T23:59:39Z",
  "description": "is there already a ticket about this place? At least this room and i bet room west also is actuallz a green grove - it is BELOW the ridges south and north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "628e9f9e5416deb7ef570b535f1b50ff",
  "rooms": [
    {
      "authored": {
        "centre": [
          38,
          -53
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          38,
          -53,
          6.81725549697876
        ]
      },
      "key": "mume:11456213",
      "map_id": "555",
      "mmapper_cell": [
        38,
        -53,
        0
      ],
      "name": "Outside a Grove"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-06T23:59:45.180Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: batch mapedit-1107-tharbad (branch mapedit/1107-tharbad, 2026-11-07): OPEN: needs height statements (rooms 555 and 554's west neighbour a grove below the ridges), outside batch C's files; hand-over to the coordinator. Undo: drop the line from its spec. Visual acceptance: needs-verification (the user's look).

## Related

Sent through the share Worker (FEAT.125). The request asks whether a ticket exists: none for room 555 itself; its neighbours are FEAT.170 (Grove of Rowans 554, the tree way in) and FEAT.171 (a levee way at Bend in the Worn Trail 195).

Triage 2026-11-07: batch mapedit-1107-tharbad (docs/tasks/mapedit-batches-2026-11-07.md).

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-07 (batch e1-blue-mountains, branch mapedit/1107-e1-blue-mountains): Outside a Grove 555 and Between Hills 556 set into the land on their north side (HS.604 set_in 5; a side line mapedit334-valley-hill-north slope for 556 beside 555's existing one), and the hill north made of the mine block's rooms: HS.602 (745 at least 4 over 555), HS.603 (744 at least 4 over 556); they stood 1.6 and 1.8 over. Shows after the next bake (unmet steps to check in heights.json). Undo: drop HS.602-604 and the side line. Left: the ridge south of the grove (the rooms there, 622/624, lie under their own cliff; raising them would raise the forest rows they walk on; a hand ridge land shape, track P1.8) and the green grove look. Visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

---
id: "MAPEDIT.980"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d4f0e497e089a004ed8c55a8bb47d7cf"
requested_at: "2026-11-17T22:25:47Z"
closed: "2026-12-12"
---

# MAPEDIT.980 — north is also quite ugly, entrance is just black square. the opening north is too big

## Request and captured context

```json
{
  "context": {
    "current_room": "14934",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14934"
  },
  "created_at": "2026-11-17T22:25:47Z",
  "description": "north is also quite ugly, entrance is just black square. the opening north is too big",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d4f0e497e089a004ed8c55a8bb47d7cf",
  "rooms": [
    {
      "authored": {
        "centre": [
          354,
          -154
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
          354,
          -154,
          5.1273775100708
        ]
      },
      "key": "mume:11521604",
      "map_id": "14934",
      "mmapper_cell": [
        354,
        -154,
        0
      ],
      "name": "Gully"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T22:25:53.229Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Related

MAPEDIT.555 (same room, 2026: an instance with a rock lid, or at least a rock mass to the north).

Track: FEAT.272 (ways up and down, 2026-11-29) and FIX.715 (exit openings are not plain black)

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): block B3 (cave mouths on the open land: how big the bake makes them) with FIX.715 (exit openings drawn plain black). Not coded here; left open for the Caves session.

## Picture check 2026-12-11

Room 14934, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b5/MAPEDIT.980/14934-play-north.png (one orbit view, laptop).

Verdict: fail. North opening in the rock is still a flat black square cut into the cliff; smaller now but still looks like a black hole.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: fail (North opening in the rock is still a flat black square cut into the cliff; smaller now but still looks like a black hole.)

---
id: "MAPEDIT.729"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ddfd77e4551c91e9a951fbb065109325"
requested_at: "2026-11-14T16:03:58Z"
closed: "2026-12-12"
---

# MAPEDIT.729 — the stair is specified - cracked stair with missing steps. We have some similar model,

## Request and captured context

```json
{
  "context": {
    "current_room": "5047",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5047"
  },
  "created_at": "2026-11-14T16:03:58Z",
  "description": "the stair is specified - cracked stair with missing steps. We have some similar model,",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ddfd77e4551c91e9a951fbb065109325",
  "rooms": [
    {
      "authored": {
        "centre": [
          265,
          -82
        ],
        "frame": "space:the-old-castle-of-the-lone-lands",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-old-castle-of-the-lone-lands",
        "position": [
          265,
          -82,
          0
        ]
      },
      "key": "mume:15499915",
      "map_id": "5047",
      "mmapper_cell": [
        265,
        -82,
        0
      ],
      "name": "Castle Yard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:04:03.857Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Epic: FEAT.272 (exits down and up), 2026-11-17


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Changed: hand line `way_models {"up": "stair_flight_weathered"}` on Castle Yard 5047 (spec tools/place_by_hand/hand_20261201_place_exits.json): its way up to On the Castle Walls 5046 stands stacked over the yard and is drawn by the weathered stone flight with broken edges. The words' tags (crack, broken) already name that model, but pick_model() drops it for a storey-high flight by steepness; the rule half belongs to FEAT.272 S2 (look from the words).

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: mapedit/place-exits-1201
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture. Model wish entered in docs/model-requests.md with this ticket number, room and explanation.

---
id: "MAPEDIT.680"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3f16a60c52153069170a2e2778f2c1f6"
requested_at: "2026-11-13T21:13:03Z"
closed: "2026-12-12"
---

# MAPEDIT.680 — do not leave this whole patch to the north fully empty north, west, north east - place a forest, or 

## Request and captured context

```json
{
  "context": {
    "current_room": "4634",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "4634"
  },
  "created_at": "2026-11-13T21:13:03Z",
  "description": "do not leave this whole patch to the north fully empty north, west, north east - place a forest, or more hills - do something about the space",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3f16a60c52153069170a2e2778f2c1f6",
  "rooms": [
    {
      "authored": {
        "centre": [
          246.0,
          -78.0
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
          246.0,
          -78.0,
          1.43130099773407
        ]
      },
      "key": "mume:6094239",
      "map_id": "4634",
      "mmapper_cell": [
        246,
        -79,
        0
      ],
      "name": "The High Path"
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

## Outcome 2026-11-14 (batch 4 Old East Road, branch mapedit/batch4-east-road)

Fixed with hills, not forest (hand land). The empty patch north, north-west and north-east of The High Path 4634 (about 1.4) is hills, as its words say ("the hills must continue to the north"): LH.60-LH.64 in data/overlays/land_hand.json (five summits, about 1.6-2.3, over cells 243-251, -78..-74). Forest land where no room is needs code (nothing draws forest in empty cells): not done; the forest rooms 4636, 4637, 5376, 5377 keep their trees. Undo: drop LH.60-LH.64 from data/overlays/land_hand.json and bake again. Visual acceptance: pending (no captures or bake taken; hand land shows only after the next bake).

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> The empty space between rooms is still empty. You added some trees at the borders, but not in between

## Outcome (redo) 2026-11-14 (branch mapedit/accept-redo-arch)

Not fixed, back: trees in the empty cells between rooms are drawn only by the forest band (ForestBand/MapFiller in the game, bake/coarse_bodies.py band_cells() in the bake), and only for a region whose regions.json block has a `filler`; the Old East Road area's region eriador has none. Giving eriador or the area a filler plants a band round all of its ~460 forest and brush rooms (a scope for the user: "the other woods are to follow"); a room's own `region` (which the client honours) is not read by the bake's band (region by area only), so a per-room region for this patch would draw two different bands, two systems side by side. Options for the coordinator/user: (a) a filler for eriador's woods (map-wide look change), (b) the bake reads a room's own region as the client does (one region_of), then a hand region for this patch's woods (4634, 4635, 114790, 114797, 4636, 4637, 5376, 5377, 4631-4633). LH.60-64 (hills) stay.

## Triage 2026-11-30

Verdict c (failed verification, still open): LH.60-64 hills landed (342a44bc2 lineage); acceptance 2026-11-14 broken: empty cells between rooms stay empty; redo outcome: needs a forest filler for the eriador region, a scope for the user. Owner: other: forest band filler (user scope). Table: docs/tasks/triage-stale-1130.md.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

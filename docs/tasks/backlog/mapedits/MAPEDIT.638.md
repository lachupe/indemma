---
id: "MAPEDIT.638"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "682476468231595a7f73b0e9c8bfe886"
requested_at: "2026-11-13T20:10:48Z"
closed: "2026-12-12"
---

# MAPEDIT.638 — this whole area does not seem like dense woods. there are just a few trees. and it seems to be a for

## Request and captured context

```json
{
  "context": {
    "current_room": "118119",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118119"
  },
  "created_at": "2026-11-13T20:10:48Z",
  "description": "this whole area does not seem like dense woods. there are just a few trees. and it seems to be a forest path of like 7x7 rooms or something",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "682476468231595a7f73b0e9c8bfe886",
  "rooms": [
    {
      "authored": {
        "centre": [
          218.0,
          -72.0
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
          218.0,
          -72.0,
          0.98165762424469
        ]
      },
      "key": "mume:3245907",
      "map_id": "118119",
      "mmapper_cell": [
        218,
        -72,
        0
      ],
      "name": "Dense Woods"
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

Triage 2026-11-14 (arch): Put back: the woods' density and a forest path through them are the vegetation look rule (how many trees the words of a forest room give), not hand data; no hand layer says how dense a wood is. No ticket covers it yet: a FEAT for the woods' density from the words is wanted (the coordinator files it).

## Map-edit worker 2026-12-01 (mapedit/land-200-100-1201)

Changed (rule, runtime, no bake): a forest room named dense or thick (a whole word: Dense Woods, Dense Forest, Thick Forest; about 180 forest rooms) is now a deep wood, 14-16 trees close-spaced, instead of an ordinary 9-12 (data/render/forest_density.json `deep_words`, ForestStand.kind_of(), tests/active_area_smoke.gd). A wood's edge stays light. FEAT.303 (2026-11-16) already plants trees over the whole room with a path to each exit. The "forest path of like 7x7 rooms" part is the look of the 13 Dense Woods rooms; judge it with the denser planting. Undo: drop `deep_words` from data/render/forest_density.json.

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: mapedit/land-200-100-1201
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

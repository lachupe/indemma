---
id: "MAPEDIT.465"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6460d9f1f64641f3e4db4c7bc45d8617"
requested_at: "2026-11-07T01:53:15Z"
closed: "2026-12-12"
---

# MAPEDIT.465 — the up and down exits should be closer to each other and probably have something connecting them

## Request and captured context

```json
{
  "context": {
    "current_room": "12353",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12353"
  },
  "created_at": "2026-11-07T01:53:15Z",
  "description": "the up and down exits should be closer to each other and probably have something connecting them",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6460d9f1f64641f3e4db4c7bc45d8617",
  "rooms": [
    {
      "authored": {
        "centre": [
          271.0,
          -171.0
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
          271.0,
          -171.0,
          -0.388934791088104
        ]
      },
      "key": "mume:14119973",
      "map_id": "12353",
      "mmapper_cell": [
        271,
        -171,
        0
      ],
      "name": "At the Bottom of the Falls"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): height statement HS.160 (heights_hand.json): the Cascade (12354) at least 4 units over the Bottom of the Falls (12353), so the ground drops between them and MAPEDIT.25's waterfall and the climb stand on the drop. After the next bake. Undo: drop HS.160. Visual acceptance: pending.

Note 2026-11-07 (main coordinator, via the map-edit coordinator): HS.160 (the Glanduin cascade, 12354 over 12353) now asks 3.0 instead of 4.0, because the height solve reaches only 3.0. MAPEDIT.25's waterfall drop is 3.0 for now.

Epic: FEAT.272 (exits down and up), 2026-11-17

## Root cause (2026-12-02)

Covered by FIX.795 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Picture check 2026-12-11

Room 12353, picture arch ~/mume/storage/mapedit-shots-1211/eregion/b1/MAPEDIT.465/12353-play-north.png (one orbit view, laptop).

Verdict: fail. Falls entrance is a huge tilted slab, far too big (user: ~4x). No visible link between the up and down exits; the exits are not close to each other.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.

Picture check verdict at the time: fail (Falls entrance is a huge tilted slab, far too big (user: ~4x). No visible link between the up and down exits; the exits are not close to each other.)

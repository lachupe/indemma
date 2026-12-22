---
id: "MAPEDIT.246"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "adfef22492aabf86e795ce6aff8d84ac"
requested_at: "2026-10-31T22:54:39Z"
closed: "2026-12-16"
---

# MAPEDIT.246 — why are there rocks to the west, blocking the passage to the actual grey havens? Also, i guess the b

## Request and captured context

```json
{
  "context": {
    "current_room": "257",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "257"
  },
  "created_at": "2026-10-31T22:54:39Z",
  "description": "why are there rocks to the west, blocking the passage to the actual grey havens? Also, i guess the bridge is somehow 3-way? Or how does it work here?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "adfef22492aabf86e795ce6aff8d84ac",
  "rooms": [
    {
      "authored": {
        "centre": [
          63.0,
          -76.0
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
          63.0,
          -76.0,
          0.304847836494446
        ]
      },
      "key": "mume:14772747",
      "map_id": "257",
      "mmapper_cell": [
        63,
        -76,
        0
      ],
      "name": "Bridge before the Grey Havens"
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

Outcome 2026-11-07 (batch e2-harlond, branch mapedit/1107-e2-harlond): nothing written in the layer. The three ways are real in the words (Bridge before the Grey Havens 257: "A small path leads north onto rocky cliffs while an impressive iron gate rises up directly west. A well- travelled road continues away from the gate and off of the bridge to the south"; Harlond East Gate 1122 east to 257). The river runs east to west under it (A Fast Flowing River 1375 west to Beneath a Large Bridge 1384, then north into the sea), so the deck crosses it north-south and the gate's way meets its west side: a -| shape, as the user guessed. The game draws only a straight north-south deck (PropSlots.span_slot(); an L only for exactly two ways, a cross for four): the west arm to the gate has no deck. Left: a T-junction deck piece (north, south and west arms) in the bridge builder, code, bridges track (FEAT.124); the rocks west of the gate are FEAT.169's. Undo: nothing to undo. Visual acceptance: pending.

## Batch 2026-11-01

Not geometry: routed to FEAT.169 (no rocks on ways); the three-way bridge is a question for the user. See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: folded into MAPEDIT.1423, the one bridge ticket (with a review of all bridge models).

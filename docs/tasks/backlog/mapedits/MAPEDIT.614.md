---
id: "MAPEDIT.614"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e1d8f7feb435257f20e420d49b3707ed"
requested_at: "2026-11-13T19:19:29Z"
closed: "2026-11-20"
---

# MAPEDIT.614 — western wall missing

## Request and captured context

```json
{
  "context": {
    "current_room": "102570",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102570"
  },
  "created_at": "2026-11-13T19:19:29Z",
  "description": "western wall missing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e1d8f7feb435257f20e420d49b3707ed",
  "rooms": [
    {
      "authored": {
        "centre": [
          215.0,
          -4.0
        ],
        "frame": "space:fornost-erain",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          215.0,
          -4.0,
          0.0
        ]
      },
      "key": "fp:22187f594ba1",
      "map_id": "102570",
      "mmapper_cell": [
        213,
        0,
        0
      ],
      "name": "Ancient Gardens"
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

Outcome 2026-11-14 (batch 7-9, branch mapedit/batch7-9): Ancient Gardens 102570's west side (no way out) is closed by a low garden wall (boundaries west stone, side kind low_wall; spec tools/place_by_hand/hand_20261114_fornost_ruins.json); it had no border at all (an outdoor side with no exit is closed only by a statement). Decided by Fable, 2026-11-14: the garden a low wall, the rubble lot the town's stone wall, the ruins a ruined wall. Undo: drop the spec's 102570 line. Visual acceptance: pending.

## Acceptance 2026-11-14: broken

The user's words (tools/accept.py, 2026-11-14-1722.json):

> It is there, but it is a wrong wall, i would say. The low stones wall was used, while everywhere else big house or city walls are used

## Outcome (redo) 2026-11-14 (branch mapedit/accept-redo-arch)

Ancient Gardens 102570's west side (no way out) is closed by the town's own stone wall, as the rubble lot 102593 beside it, not the low garden wall: the spec line's `side_kinds` west low_wall is dropped, `boundaries` west stone kept (tools/place_by_hand/hand_20261114_fornost_ruins.json, spec hand-20261114-fornost-ruins). The user's words overturn the earlier Fable call for the garden. Drawing only: no land, heights or water change. Undo: put the side_kinds west low_wall back in the spec's 102570 line and apply it again. Visual acceptance: pending (the package bake).

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 102570 west: still the low rough-block garden wall, not the town's stone wall as the user asked.

Look at: 102570-side-west

Pictures:
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.614/102570-play-west.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.614/102570-side-west.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.614/102570-overview.png
- <storage>/ticket-shots/2026-11-15-0955b/MAPEDIT.614/102570-close.png

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): a hand side line `mapedit1119-ancient-gardens-west-wall` (kind wall) in data/overlays/sides_hand.json closes Ancient Gardens 102570's west side with the town's stone wall, the strongest side evidence, over the garden reading of a low wall. Shows after a bake. Undo: delete the line. Visual acceptance: pending.
